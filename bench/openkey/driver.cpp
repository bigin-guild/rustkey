// OpenKey engine head-to-head: the same corpus, keys and timing as
// rust/bench, through OpenKey's own entry point, vKeyHandleEvent. Settings are
// OpenKey's shipped defaults (macOS/ModernKey/AppDelegate.m), except old tone
// placement to match Rustkey's (vUseModernOrthography = 0).

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

#include "Engine.h"

int vLanguage = 1;
int vInputType = 0;  // Telex
int vFreeMark = 0;
int vCodeTable = 0;  // Unicode
int vCheckSpelling = 1;
int vUseModernOrthography = 0;  // old style, like Rustkey's default
int vQuickTelex = 0;
int vSwitchKeyStatus = 0;
int vRestoreIfWrongSpelling = 0;
int vFixRecommendBrowser = 1;
int vUseMacro = 1;
int vUseMacroInEnglishMode = 1;
int vAutoCapsMacro = 0;
int vSendKeyStepByStep = 0;
int vUseSmartSwitchKey = 1;
int vUpperCaseFirstChar = 0;
int vTempOffSpelling = 0;
int vAllowConsonantZFWJ = 0;
int vQuickStartConsonant = 0;
int vQuickEndConsonant = 0;
int vRememberCode = 1;
int vOtherLanguage = 1;
int vTempOffOpenKey = 0;

namespace {

struct Row { std::string keys; std::string expected; };
struct Scenario { std::string name; std::vector<Row> rows; };

vKeyHookState* hook = nullptr;

int keycode(char c) {
    switch (c >= 'A' && c <= 'Z' ? c - 'A' + 'a' : c) {
        case 'a': return 0; case 's': return 1; case 'd': return 2; case 'f': return 3;
        case 'h': return 4; case 'g': return 5; case 'z': return 6; case 'x': return 7;
        case 'c': return 8; case 'v': return 9; case 'b': return 11; case 'q': return 12;
        case 'w': return 13; case 'e': return 14; case 'r': return 15; case 'y': return 16;
        case 't': return 17; case '1': return 18; case '2': return 19; case '3': return 20;
        case '4': return 21; case '6': return 22; case '5': return 23; case '9': return 25;
        case '7': return 26; case '8': return 28; case '0': return 29; case 'o': return 31;
        case 'u': return 32; case 'i': return 34; case 'p': return 35; case 'l': return 37;
        case 'j': return 38; case 'k': return 40; case ',': return 43; case 'n': return 45;
        case 'm': return 46; case '.': return 47; case ' ': return 49;
        default: return -1;
    }
}

void appendUtf8(std::string& out, char16_t c) {
    if (c < 0x80) {
        out += static_cast<char>(c);
    } else if (c < 0x800) {
        out += static_cast<char>(0xC0 | (c >> 6));
        out += static_cast<char>(0x80 | (c & 0x3F));
    } else {
        out += static_cast<char>(0xE0 | (c >> 12));
        out += static_cast<char>(0x80 | ((c >> 6) & 0x3F));
        out += static_cast<char>(0x80 | (c & 0x3F));
    }
}

// What the mac app (OpenKey.mm, SendNewCharString) types for one charData item.
char16_t decode(Uint32 data) {
    if (data & PURE_CHARACTER_MASK) return static_cast<char16_t>(data);
    if (!(data & CHAR_CODE_MASK)) return static_cast<char16_t>(keyCodeToCharacter(data));
    return static_cast<char16_t>(data);  // vCodeTable 0: Unicode
}

void press(std::u16string& text, char c) {
    const Uint16 code = static_cast<Uint16>(keycode(c));
    const Uint8 caps = (c >= 'A' && c <= 'Z') ? 1 : 0;
    vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, code, caps, false);
    switch (hook->code) {
        case vWillProcess:
        case vRestore:
        case vRestoreAndStartNewSession: {
            for (int i = 0; i < hook->backspaceCount && !text.empty(); ++i) text.pop_back();
            for (int k = hook->newCharCount - 1; k >= 0; --k) text += decode(hook->charData[k]);
            if (hook->code != vWillProcess) text += static_cast<char16_t>(c);
            if (hook->code == vRestoreAndStartNewSession) startNewSession();
            break;
        }
        case vReplaceMaro: {
            for (int i = 0; i < hook->backspaceCount && !text.empty(); ++i) text.pop_back();
            for (Uint32 data : hook->macroData) text += decode(data);
            text += static_cast<char16_t>(c);
            break;
        }
        default:
            text += static_cast<char16_t>(c);
    }
}

double nearestRank(const std::vector<double>& sorted, double percentile) {
    size_t rank = static_cast<size_t>(std::ceil(percentile / 100.0 * sorted.size()));
    rank = std::max<size_t>(1, std::min(rank, sorted.size()));
    return sorted[rank - 1];
}

bool load(const std::string& path, Scenario& out, std::string& error) {
    std::ifstream in(path);
    if (!in) { error = "cannot read " + path; return false; }
    std::string line;
    int number = 0;
    while (std::getline(in, line)) {
        ++number;
        if (line.empty() || line[0] == '#') continue;
        size_t tab = line.find('\t');
        if (tab == std::string::npos) { error = path + ":" + std::to_string(number) + ": expected keys<TAB>expected"; return false; }
        Row row{line.substr(0, tab), line.substr(tab + 1)};
        for (char c : row.keys) {
            if (keycode(c) < 0) { error = path + ":" + std::to_string(number) + ": no key for '" + c + "'"; return false; }
        }
        out.rows.push_back(row);
    }
    if (out.rows.empty()) { error = path + " has no rows"; return false; }
    size_t slash = path.find_last_of('/');
    std::string base = slash == std::string::npos ? path : path.substr(slash + 1);
    out.name = base.substr(0, base.find_last_of('.'));
    return true;
}

}  // namespace

int main(int argc, char** argv) {
    int iterations = 200;
    std::vector<std::string> paths;
    for (int i = 1; i < argc; i += 2) {
        if (i + 1 >= argc) { std::fprintf(stderr, "openkey-bench: %s needs a value\n", argv[i]); return 1; }
        if (std::strcmp(argv[i], "--iterations") == 0) iterations = std::atoi(argv[i + 1]);
        else if (std::strcmp(argv[i], "--corpus") == 0) paths.push_back(argv[i + 1]);
        else { std::fprintf(stderr, "openkey-bench: unknown argument %s\n", argv[i]); return 1; }
    }
    if (iterations <= 0 || paths.empty()) {
        std::fprintf(stderr, "openkey-bench: give --iterations N and at least one --corpus\n");
        return 1;
    }

    std::vector<Scenario> scenarios(paths.size());
    for (size_t i = 0; i < paths.size(); ++i) {
        std::string error;
        if (!load(paths[i], scenarios[i], error)) { std::fprintf(stderr, "openkey-bench: %s\n", error.c_str()); return 1; }
    }

    hook = static_cast<vKeyHookState*>(vKeyInit());

    for (const Scenario& s : scenarios) {
        for (const Row& row : s.rows) {
            std::u16string text;
            for (char c : row.keys) press(text, c);
            press(text, ' ');
            while (!text.empty() && text.back() == u' ') text.pop_back();
            std::string word;
            for (char16_t c : text) appendUtf8(word, c);
            if (word != row.expected) {
                std::fprintf(stderr, "openkey-bench: check failed in %s: %s gave \"%s\", expected \"%s\"\n",
                             s.name.c_str(), row.keys.c_str(), word.c_str(), row.expected.c_str());
                return 1;
            }
        }
    }

    std::printf("engine,scenario,keys,iterations,ns_per_key_p50,ns_per_key_p99\n");
    for (const Scenario& s : scenarios) {
        startNewSession();
        size_t keys = 0;
        for (const Row& row : s.rows) keys += row.keys.size() + 1;
        std::vector<double> samples;
        std::u16string sink;
        for (int round = 0; round < 3 + iterations; ++round) {
            auto start = std::chrono::steady_clock::now();
            for (const Row& row : s.rows) {
                for (char c : row.keys) {
                    vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, static_cast<Uint16>(keycode(c)),
                                    (c >= 'A' && c <= 'Z') ? 1 : 0, false);
                }
                vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, 49, 0, false);
            }
            auto ns = std::chrono::duration<double, std::nano>(std::chrono::steady_clock::now() - start).count();
            if (round >= 3) samples.push_back(ns / keys);
        }
        std::sort(samples.begin(), samples.end());
        std::printf("openkey,%s,%zu,%d,%.1f,%.1f\n", s.name.c_str(), keys, iterations,
                    nearestRank(samples, 50.0), nearestRank(samples, 99.0));
    }
    return 0;
}
