#ifndef VIETKEY_H
#define VIETKEY_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
    VIETKEY_PASS_THROUGH = 0,
    VIETKEY_REPLACE = 1,
    VIETKEY_REPLACE_AND_PASS = 2,
} vietkey_action;

typedef struct {
    vietkey_action action;
    const char *text;
    size_t text_len;
    size_t backspaces;
    /* Leading Unicode scalars of the word the replacement leaves as they were. */
    size_t kept;
} vietkey_result;

void vietkey_init(int tone_style);
void vietkey_set_input_method(int method);
vietkey_result vietkey_process_key(uint16_t keycode, uint64_t flags, int secure_input);
vietkey_result vietkey_process_char(uint16_t keycode, uint32_t ch, uint64_t flags, int secure_input);
void vietkey_reset(void);
void vietkey_set_mode(int english);
void vietkey_set_tone_style(int tone_style);
void vietkey_set_capitalize_sentences(int on);
void vietkey_set_escape_restores(int on);
void vietkey_set_quick_telex(int on);
void vietkey_set_quick_consonants(int on);
/* The keys the last restoring Escape gave back, as typed (the word to learn); valid until the next key, NULL before any Escape. */
const char *vietkey_escaped_keys(void);
void vietkey_add_learned_word(const char *word);
/* The word the keys type with the current settings; valid until the next call, NULL for NULL or invalid UTF-8. */
const char *vietkey_render_keys(const char *keys);
/* 1 when the keys type the word in either tone style and either input method; 0 otherwise or for NULL or invalid UTF-8. */
int32_t vietkey_keys_type(const char *keys, const char *word);
void vietkey_clear_learned_words(void);
int32_t vietkey_set_abbreviations(const char *tsv);
// The returned text lives until the next call: copy it, and call from the main thread only.
const char *vietkey_normalize_abbreviations(const uint8_t *bytes, size_t len, int32_t *line);
const char *vietkey_builtin_abbreviations(void);

#ifdef __cplusplus
}
#endif

#endif
