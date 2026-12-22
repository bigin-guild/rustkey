# TÀI LIỆU THIẾT KẾ BỘ GÕ TIẾNG VIỆT CHO macOS
## Phiên bản: 1.0 — Tháng 12/2026
### Kiến trúc: Rust Engine + Swift Shell (CGEventTap)

---

## MỤC LỤC

1. [Tổng quan & Mục tiêu](#1-tổng-quan--mục-tiêu)
2. [Kiến trúc tổng thể](#2-kiến-trúc-tổng-thể)
3. [Cấu trúc Project](#3-cấu-trúc-project)
4. [Luồng dữ liệu khi gõ phím](#4-luồng-dữ-liệu-khi-gõ-phím)
5. [Engine Rust — Thiết kế chi tiết](#5-engine-rust--thiết-kế-chi-tiết)
6. [Auto-restore tiếng Anh — Gõ lẫn lộn Anh/Việt mượt mà](#6-auto-restore-tiếng-anh)
7. [Swift Shell — Thiết kế chi tiết](#7-swift-shell--thiết-kế-chi-tiết)
8. [Các vấn đề hệ thống bắt buộc phải xử lý](#8-các-vấn-đề-hệ-thống-bắt-buộc-phải-xử-lý)
9. [Quyền riêng tư](#9-quyền-riêng-tư)
10. [Build, ký code và phân phối](#10-build-ký-code-và-phân-phối)
11. [Lộ trình phát triển](#11-lộ-trình-phát-triển)
12. [Tài liệu tham khảo](#12-tài-liệu-tham-khảo)

---

## 1. TỔNG QUAN & MỤC TIÊU

### 1.1. Bối cảnh

Bộ gõ mặc định của macOS (dựa trên engine UniKey) xử lý văn bản theo từng cụm từ
và hiển thị gạch chân dưới từ đang gõ. Cơ chế này xung đột với trình duyệt nhân
Chromium (Chrome, Cốc Cốc) và các ứng dụng như Word, Excel, gây ra:

- Chữ bị gạch chân, nhảy ký tự hoặc dính nét khi gõ nhanh
- Mất dấu, đảo ngược ký tự
- Lỗi mất chữ trên Spotlight, Google Docs, các app chat

Các bộ gõ bên thứ ba (EVKey, OpenKey, GõViệt, Gõ Nhanh...) vô hiệu hóa hoàn toàn
cơ chế gạch chân này nên gõ mượt hơn trên mọi ứng dụng.

### 1.2. Lý do tự viết bộ gõ mới

- EVKey: miễn phí nhưng **mã nguồn đóng** — trang GitHub không chứa mã nguồn thực,
  từng bị cộng đồng chỉ trích vi phạm GPLv3 của UniKey. Đã ngừng phát triển 2025,
  tuy nhiên tháng 11/2026 bất ngờ phát hành bản 6.1.1 cho Windows.
- OpenKey: mã nguồn mở (GPL) nhưng ngừng cập nhật từ 2022.
- XKey, PHTV: mã nguồn mở, tối ưu Apple Silicon, nhưng chưa hoàn hảo trên Intel.
- **Cơ hội:** viết bộ gõ riêng bằng Rust + Swift, mã nguồn mở 100%, kiểm soát
  hoàn toàn trải nghiệm, học từ thói quen người dùng.

### 1.3. Mục tiêu chất lượng

| Chỉ số | Mục tiêu |
|---|---|
| Độ trễ xử lý phím | < 1ms |
| RAM (physical footprint) | < 15MB khi chờ trong menu bar và khi gõ; không tính khi cửa sổ Settings đã mở |
| Tỷ lệ auto-restore tiếng Anh đúng | ≥ 95% |
| Từ còn lại xử lý bằng | 1 lần ESC hoặc phím tắt |
| Trải nghiệm đích | Người dùng không bao giờ phải nghĩ đến bộ gõ |

---

## 2. KIẾN TRÚC TỔNG THỂ

### 2.1. Hai lựa chọn kiến trúc trên macOS

| Tiêu chí | InputMethodKit (IMK) | CGEventTap (hook hệ thống) |
|---|---|---|
| Cách hoạt động | Input method chính thức của macOS | Bắt keydown toàn hệ thống, bơm phím đã chuyển đổi vào app đích |
| Ưu điểm | Tích hợp sâu, hoạt động cả Spotlight, không cần quyền Accessibility | Không gạch chân CJK, Undo Cmd+Z hoạt động, kiểm soát hoàn toàn |
| Nhược điểm | Bắt buộc gạch chân composition, API cũ và rối, không tương thích Swift Concurrency | Cần quyền Accessibility, race condition, một số app chặn event tổng hợp |
| Ai dùng | Bộ gõ mặc định, VietTelex, VieLotus-IM | EVKey, OpenKey, GõViệt, Gõ Nhanh, TuiGoAI |

### 2.2. Quyết định: CGEventTap hybrid

**Chọn CGEventTap** vì mục tiêu số 1 là loại bỏ hoàn toàn gạch chân composition —
chính là lỗi của bộ gõ mặc định mà ta muốn khắc phục.

Kiến trúc hybrid đã được kiểm chứng bởi GõViệt và Gõ Nhanh:

```
┌─────────────────────────────────────────────┐
│              SWIFT SHELL (app)              │
│  EventTapManager → TextInjector → AppProfiles│
│  SecureInputDetector → MenuBar → Settings   │
└──────────────────┬──────────────────────────┘
                   │ C FFI (cbindgen)
┌──────────────────▼──────────────────────────┐
│            RUST ENGINE (staticlib)          │
│  telex / vni / syllable / tone /            │
│  auto_restore / abbreviations / buffer      │
│  Thuần std, zero OS dependency, 100% test   │
└─────────────────────────────────────────────┘
```

Lý do tách engine:
- Logic Telex/VNI là xử lý chuỗi thuần, không phụ thuộc hệ điều hành
- Test được đầy đủ mà không cần macOS
- Tái sử dụng đa nền tảng (Windows, Linux) nếu sau này mở rộng

---

## 3. CẤU TRÚC PROJECT

```
vietkey/
├── rust/
│   ├── engine/                  # Engine thuần Rust, zero OS dependency
│   │   ├── src/
│   │   │   ├── lib.rs
│   │   │   ├── telex.rs         # Transform Telex (aa→â, dd→đ, s/f/r/x/j→dấu)
│   │   │   ├── vni.rs           # Transform VNI (a1→á, o7→ơ...)
│   │   │   ├── syllable.rs      # Validate âm tiết: phụ âm đầu + âm đệm + vần + thanh
│   │   │   ├── tone.rs          # Đặt dấu: kiểu cũ (òa) / mới (oà)
│   │   │   ├── auto_restore.rs  # Nhận diện từ tiếng Anh (text, expect, window...)
│   │   │   ├── abbreviations.rs # Gõ tắt (vn → Việt Nam), load từ JSON
│   │   │   ├── buffer.rs        # Buffer từ đang gõ, trạng thái, ESC rollback
│   │   │   └── config.rs        # Phương thức gõ, kiểu dấu, danh sách loại trừ
│   │   ├── tests/
│   │   │   ├── corpus/          # Test data-driven dạng TSV
│   │   │   │   ├── telex_cases.tsv
│   │   │   │   ├── vni_cases.tsv
│   │   │   │   ├── auto_restore_cases.tsv
│   │   │   │   └── known_limitations.tsv
│   │   │   └── engine_tests.rs
│   │   └── Cargo.toml           # Chỉ dùng std, không crate ngoài (hot path <1ms)
│   │
│   └── ffi/                     # C ABI bridge sang Swift
│       ├── src/
│       │   ├── lib.rs
│       │   └── c_api.rs         # extern "C" functions
│       ├── cbindgen.toml        # Sinh header vietkey.h tự động
│       └── Cargo.toml           # crate-type = ["staticlib"]
│
├── macos/                       # Swift shell (app menu bar)
│   ├── project.yml              # Định nghĩa Xcode project bằng xcodegen
│   ├── Sources/
│   │   ├── App/
│   │   │   ├── AppDelegate.swift
│   │   │   ├── MenuBar.swift          # Icon trạng thái VI/EN, 🔒 secure input
│   │   │   └── SettingsView.swift     # SwiftUI settings
│   │   ├── Input/
│   │   │   ├── EventTapManager.swift  # CGEventTap + watchdog tự hồi phục
│   │   │   ├── TextInjector.swift     # Bơm phím đã chuyển đổi + chống race
│   │   │   └── InjectionStrategy.swift# Chiến lược theo app
│   │   ├── System/
│   │   │   ├── AppProfiles.swift      # Nhớ chế độ VI/EN theo app + loại trừ
│   │   │   ├── SecureInputDetector.swift
│   │   │   └── Permissions.swift      # Xin/quản quyền Accessibility
│   │   └── Bridge/
│   │       └── Generated/
│   │           └── vietkey.h          # Header sinh bởi cbindgen
│   └── Tests/
│       └── ShellTests.swift
│
├── scripts/
│   ├── build.sh
│   └── sign.sh                  # Ký bằng cert ổn định để quyền Accessibility
│                                # không bị reset sau mỗi lần build lại
├── Makefile                     # make install / test / dmg
└── docs/
    └── ATTRIBUTION.md           # Ghi nhận tham khảo UniKey/vi-rs/bamboo-core
```

### Công cụ build cần cài

```bash
brew install xcodegen cbindgen   # sinh Xcode project + C header
rustup install stable            # target x86_64-apple-darwin cho Mac Intel
```

---

## 4. LUỒNG DỮ LIỆU KHI GÕ PHÍM

```
KeyDown → CGEventTap (Swift)
        → gọi FFI: vietkey_process_key(keycode, flags)
        → Rust engine cập nhật buffer, trả về:
           { action: PASS_THROUGH | REPLACE,
             output: "việt",
             backspace_count: 4 }
        → Nếu REPLACE: TextInjector gửi N lần backspace + chuỗi output
           (dùng CGEvent có đánh dấu để tránh vòng lặp event tap)
        → Nếu PASS_THROUGH: cho phím gốc đi tiếp
```

---

## 5. ENGINE RUST — THIẾT KẾ CHI TIẾT

### 5.1. Nguyên tắc

- **Thuần `std`, không crate ngoài** trong hot path — logic Telex/VNI là xử lý
  chuỗi thuần, không cần tokio hay serde. Mục tiêu latency <1ms, RAM <15MB.
- **Test data-driven bằng TSV:** mỗi dòng là `input → expected_output`. Đây là
  cách GõViệt quản lý 14 test suite và hàng trăm edge case tiếng Việt
  (trương, thủy, dưồng...) mà không viết test thủ công.
- Tham khảo/tái sử dụng engine mã nguồn mở có sẵn để tiết kiệm 60–70% công sức:
  - **bamboo-core** (crates.io): engine Rust hiệu năng cao, O(1) scaling,
    hỗ trợ Telex/VNI, thiết kế cho macOS/Linux/Windows/Web
  - **vi-rs**: engine dùng trong GõKey

### 5.2. Các module chính

**buffer.rs** — Trạng thái từ đang gõ:
- Buffer các ký tự đã gõ của từ hiện tại
- Lịch sử transform để rollback khi ESC hoặc backspace
- Reset buffer khi: nhấn Space/Enter, đổi app, event tap được bật lại

**telex.rs / vni.rs** — Transform:
- Telex: aa→â, aw→ă, ee→ê, oo→ô, ow→ơ, uw→ư, dd→đ
- Dấu thanh: s(ắc) f(huyền) r(hỏi) x(ngã) j(nặng)
- VNI: chữ số cuối từ → dấu (a1→á, o7→ơ, a8→â, u9→ư...)
- Xử lý thứ tự gõ linh hoạt (gõ dấu trước vần cũng được)

**tone.rs** — Kiểu đặt dấu:
- Kiểu cũ (UniKey mặc định): `òa`, `oè`
- Kiểu mới (chuẩn Unicode): `oà`, `oè`
- Cấu hình được theo người dùng

**syllable.rs** — Validate âm tiết tiếng Việt (xem mục 6.2)

**auto_restore.rs** — Xem mục 6

**abbreviations.rs** — Gõ tắt:
- Load từ file JSON trong ~/Library/Application Support/
- Mở rộng khi nhấn Space hoặc ký tự kết thúc từ

---

## 6. AUTO-RESTORE TIẾNG ANH

Mục tiêu: gõ lẫn lộn Anh/Việt mượt mà — người dùng không phải tắt/bật bộ gõ
hay chuyển chế độ liên tục.

### 6.1. Ba cơ chế bổ sung nhau

**Cơ chế 1 — Auto-restore theo ngữ âm học (quan trọng nhất):**

Khi gõ tiếng Anh bằng Telex, các ký tự bị "ăn" thành dấu: `text` → `tex́t`,
`expect` → `expêct`, `window` → `wińdow`. Bộ gõ tự khôi phục về từ tiếng Anh
gốc ngay khi nhấn Space, qua 3 lớp luật (kiểm tra theo thứ tự):

1. **Từ điển từ dễ nhầm:** ~100 từ tiếng Anh hay va chạm với Telex
   (`text`, `expect`, `perfect`, `user`, `push`, `sort`, `window`...)
2. **Từ điển thuật ngữ chuyên ngành:** ~116+ thuật ngữ kỹ thuật/lập trình
   (`index`, `linux`, `sort`, `push`...) — người dùng tự bổ sung được
3. **Luật ngữ âm tiếng Việt (phonotactics):** từ tạo cấu trúc âm tiết
   KHÔNG hợp lệ trong tiếng Việt (ví dụ `xt` cuối từ, `ct` không phải vần)
   → chắc chắn là tiếng Anh → khôi phục

**Cơ chế 2 — Xử lý từ "không thể tự nhận":**

Vấn đề khó nhất: từ tiếng Anh tạo ra âm tiết Việt hợp lệ (`box`, `mix`, `as`,
`em`, `telex`) không thể phân biệt bằng luật. Giải pháp theo tầng:

- **Phím ESC rollback:** gõ `box` bị thành `bôx`? Nhấn ESC ngay để hoàn tác
  từ đó — nhanh hơn nhiều so với chuyển chế độ
- **Ghi nhớ từ đã sửa (self-learning):** lần đầu user sửa thủ công, bộ gõ
  ghi nhớ; từ lần sau tự giữ nguyên tiếng Anh. Càng dùng càng chính xác
- **Từ điển cá nhân:** thêm sẵn các từ hay dùng vào danh sách loại trừ

**Cơ chế 3 — Nhớ chế độ theo ứng dụng:**

- Mở terminal, IDE, Adobe, game → tự chuyển sang tiếng Anh
- Mở Word, Notes, trình chat → tự về tiếng Việt
- Trạng thái ghi nhớ riêng cho từng app (bundle ID), lần sau vào lại là đúng
- Tự tắt khi user chuyển sang bàn phím tiếng Nhật/Hàn/Trung

**Bổ sung — Phím tắt chuyển VI/EN tức thì:**

- Một phím tắt toàn hệ thống (ví dụ `Option+Z`) chuyển chế độ ÁP DỤNG CHO MỌI APP
- Điểm mấu chốt: chuyển chế độ phải là TRẠNG THÁI CỦA BỘ GÕ, không phải của
  bàn phím hệ thống — như vậy icon trạng thái và hành vi mới nhất quán
  (bài học từ EVKey bản mới: trước đây Win+Space chỉ đổi bàn phím hệ thống,
  icon khay không biết gì)

### 6.2. Hàm lõi: is_valid_vietnamese_syllable

Cấu trúc âm tiết tiếng Việt: `phụ âm đầu (tùy chọn) + âm đệm + vần + thanh`

Bảng phụ âm đầu hợp lệ: b, c, ch, d, đ, g, gh, gi, h, kh, l, m, n, ng, ngh,
nh, p, ph, qu, r, s, t, th, tr, v, x

Bảng vần: tổ hợp nguyên âm + phụ âm cuối hợp lệ (c, m, n, ng, nh, p, t, ch)

Luật từ chối tiếng Anh (ví dụ):
- Phụ âm cuối không tồn tại trong tiếng Việt: `ct` (expect), `xt` (text)
- Cụm phụ âm đầu không hợp lệ: `sp` (sort → sórt không hợp lệ nhưng sort là
  từ điển), `str`, `fl`...
- Nguyên âm đôi không hợp lệ trong tiếng Việt: `ui` trong `build` (tùy ngữ cảnh)

### 6.3. Giới hạn cố hữu — PHẢI CHẤP NHẬN

- Từ tiếng Anh trùng âm tiết Việt hợp lệ (`test` → `tét`, `list` → `lít`,
  `box` → `bôx`) KHÔNG THỂ tự khôi phục bằng luật ngữ âm — chỉ giải quyết
  bằng từ điển tần suất hoặc học từ người dùng
- **Tính năng "sửa ngược cả câu" nên để MẶC ĐỊNH TẮT:** gõ câu tiếng Anh dài
  (`"His car is"`) sẽ bị biến thành `"Hí cả í"` vì lúc gõ chưa có gì báo hiệu
  cả câu là tiếng Anh — sửa ngược dễ sai hơn đúng

### 6.4. Triển khai trong engine Rust

1. `auto_restore.rs`: hàm `is_valid_vietnamese_syllable(buffer)` — kiểm tra
   cấu trúc theo bảng ngữ âm. Nếu từ hiện tại không hợp lệ khi nhấn Space →
   trả về chuỗi gốc chưa qua Telex
2. Bảng từ dễ nhầm + thuật ngữ dạng `phf::Map` hoặc nhúng file
   (`include_str!`) — kiểm tra TRƯỚC luật ngữ âm
3. Lớp học: ghi các từ user từng ESC-rollback vào file JSON trong
   `~/Library/Application Support/`, load lúc khởi động
4. `AppProfiles.swift`: theo dõi frontmost app qua `NSWorkspace`, lưu map
   bundle-ID → chế độ, tự chuyển khi app đổi

---

## 7. SWIFT SHELL — THIẾT KẾ CHI TIẾT

### 7.1. EventTapManager.swift

- Tạo CGEventTap tại `.cghidEventTap` với `.defaultTap` (được phép consume)
- **Watchdog:** timer kiểm tra tap còn sống; xử lý flag
  `kCGEventTapDisabledByTimeout` và `kCGEventTapDisabledByUserInput`
  ngay trong callback để tự kích hoạt lại
- Khi tap được bật lại: **reset buffer về trạng thái từ mới** thay vì sửa
  tiếp trên từ đã lệch — tránh xóa nhầm chữ
- Lắng nghe `NSWorkspaceSessionDidResignActive` / `DidBecomeActive`
  để tái tạo tap sau khi chuyển user

### 7.2. TextInjector.swift — Chống race condition

- CGEventTap callback có thể bị gọi đồng thời; cần:
  - Đánh dấu các event do chính mình bơm (qua event field hoặc flag)
    để không xử lý lại → tránh vòng lặp
  - Ghim process đích khi đang inject
- Chiến lược inject theo app (InjectionStrategy enum, map theo bundle ID):
  - **Terminal/Cursor:** inject từng ký tự có delay nhỏ
  - **Chromium (Chrome, Cốc Cốc, Edge):** chiến lược "chọn rồi gõ lại"
    thay vì bơm backspace thông thường
  - **Adobe apps:** inject chậm + retry (thỉnh thoảng rơi mất sự kiện nhập)
  - **App thường:** bơm nhanh được

### 7.3. AppProfiles.swift

- Theo dõi frontmost app qua `NSWorkspace`
- Lưu map bundle-ID → chế độ VI/EN, tự chuyển khi app đổi
- Danh sách loại trừ (app luôn tiếng Anh): terminal, IDE, game, Adobe

### 7.4. MenuBar + Settings

- Icon trạng thái VI/EN trên menu bar
- Hiện 🔒 + tên app khi Secure Input đang bật (kèm hướng dẫn gỡ)
- Settings SwiftUI: phương thức gõ (Telex/VNI), kiểu dấu (cũ/mới),
  gõ tắt, từ điển cá nhân, danh sách loại trừ, phím tắt

---

## 8. CÁC VẤN ĐỀ HỆ THỐNG BẮT BUỘC PHẢI XỬ LÝ

### 8.1. Secure Input — vấn đề gây khó chịu nhất (ƯU TIÊN 1)

Khi một ô mật khẩu được focus (hoặc Terminal bật "Secure Keyboard Entry",
hoặc password manager đang khóa vault), macOS NGỪNG chuyển phím cho mọi
event tap — bộ gõ im lặng hoàn toàn, kể cả ở ô nhập bình thường.

Điểm nguy hiểm: có app BẬT Secure Input rồi QUÊN TẮT (Chrome hay bị), khiến
bộ gõ ngừng hoạt động ở mọi nơi mà người dùng không hiểu lý do.

Giải pháp:
- Kiểm tra `IsSecureEventInputEnabled()` ngay đầu mỗi lần xử lý phím —
  nếu bật thì bypass sạch, không xử lý, không log
- Chỉ coi là secure khi SUBROLE của ô nhập khớp CHÍNH XÁC — subrole thiếu/
  không đọc được phải coi là KHÔNG secure. False positive = tắt gõ tiếng
  Việt im lặng ở mọi nơi
- Không post event "health probe" khi ô mật khẩu đang focus, nếu không
  marker sẽ rơi vào app đích
- Hiện tên app đang giữ Secure Input trên menu bar kèm hướng dẫn gỡ

### 8.2. Event tap bị macOS "giết" bất ngờ (ƯU TIÊN 2)

macOS có thể vô hiệu hóa event tap khi máy tải nặng, khi chuyển tài khoản
user, hoặc khi quyền Accessibility bị thu hồi. Nếu không xử lý, bộ gõ chết
vĩnh viễn cho đến khi khởi động lại.

→ Xem 7.1: watchdog + xử lý `kCGEventTapDisabledBy*` + reset buffer khi bật lại.

### 8.3. Quyền Accessibility bị thu hồi khi tap đang chạy (ƯU TIÊN 3)

Lỗi hệ thống nghiêm trọng Apple chưa sửa: nếu quyền Accessibility bị thu hồi
TRONG KHI event tap đang hoạt động, TOÀN BỘ bàn phím và chuột của hệ thống
treo luôn — không phải chỉ bộ gõ của mình.

→ Phát hiện sự kiện thu hồi quyền và HỦY TAP NGAY LẬP TỨC.

### 8.4. Đặc thù từng app (ƯU TIÊN 4)

→ Xem 7.2. Đây là phần "chiến đấu" tốn thời gian nhất, KHÔNG PHẢI engine gõ.

### 8.5. Debug cực kỳ khó

- Input method trên macOS KHÔNG THỂ debug bằng breakpoint — sẽ đóng băng
  toàn bộ desktop. Phải debug qua logging ra file
- InputMethodKit không tương thích Swift Concurrency (nếu sau này chuyển
  sang IMK): dùng dự án IMKSwift để có API an toàn với Swift 6

### 8.6. Ký code và phân phối (ƯU TIÊN 5)

- Ký app bằng certificate Apple Development ỔN ĐỊNH (không ad-hoc), nếu
  không quyền Accessibility reset sau mỗi lần build lại
- Phân phối ngoài Mac App Store: cần notarize qua `xcrun notarytool`,
  lưu credentials trong Keychain
- Gatekeeper sẽ chặn app chưa ký/notarize — người dùng phải cho phép thủ công

---

## 9. QUYỀN RIÊNG TƯ — YẾU TỐ SỐNG CÒN VỀ NIỆM TIN

Bộ gõ về bản chất NHÌN THẤY MỌI PHÍM người dùng gõ, nên người dùng rất nhạy
cảm. Đây là lý do nhiều người bỏ EVKey (đóng mã nguồn) để chuyển sang bộ gõ mở.

Nguyên tắc bắt buộc ngay từ đầu:
- KHÔNG ghi log phím, KHÔNG lưu văn bản, KHÔNG dùng clipboard
- KHÔNG kết nối mạng, trừ một ngoại lệ do người dùng chủ động: nút "Check for
  Updates…" trong Settings → General gửi đúng một yêu cầu HTTPS tới api.github.com
  để lấy phiên bản mới nhất, với các header cố định (User-Agent: Rustkey,
  Accept: application/vnd.github+json, Accept-Language: en), không cookie, không kèm dữ liệu gì về người dùng hay
  máy; GitHub vẫn thấy địa chỉ IP như với mọi máy chủ. Khi có bản mới và người dùng
  bấm "Update Now" (hoặc mục "Update to Rustkey <version>" trên menu), Rustkey gửi thêm
  đúng một yêu cầu HTTPS tải `Rustkey.dmg` của bản đó từ github.com, cũng với header cố
  định; chỉ cài khi macOS xác nhận chữ ký và notarization cùng nhà phát triển
- Chỉ giữ trong RAM từ hiện tại, các từ đã học và 100 từ gần nhất người dùng đã Escape một lần
- Dữ liệu học từ lưu cục bộ trong ~/Library/Application Support/
- Nói rõ các nguyên tắc này trong tài liệu và README — lấy đây làm điểm bán hàng

---

## 10. BUILD, KÝ CODE VÀ PHÂN PHỐI

```makefile
# Makefile chính
test:      cargo test + XCTest
install:   build, ký, copy vào /Applications
dmg:       đóng gói x86_64 (hoặc universal arm64+x86_64)
```

- Target build cho Mac Intel: `x86_64-apple-darwin`
- Hỗ trợ cả M-series sau này: build universal (arm64 + x86_64)

---

## 11. LỘ TRÌNH PHÁT TRIỂN

| Giai đoạn | Nội dung |
|---|---|
| Tuần 1–2 | Engine Rust + TSV tests cho Telex (chưa có UI). Chạy qua CLI nhỏ |
| Tuần 3 | FFI + EventTapManager tối giản — gõ được tiếng Việt trong TextEdit |
| Tuần 4–5 | TextInjector + chiến lược theo app (Chrome, Terminal, Word) |
| Tuần 6 | Auto-restore, gõ tắt, menu bar + Settings SwiftUI |
| Tuần 7+ | Watchdog, Secure Input, học từ, đóng gói DMG, notarization |

### Thứ tự ưu tiên xử lý các vấn đề hệ thống

| Ưu tiên | Vấn đề | Lý do |
|---|---|---|
| 1 | Secure Input detection + bypass | Không xử lý = bộ gõ "chết" im lặng, user mất niềm tin ngay |
| 2 | Watchdog event tap + xử lý DisabledBy* | Lỗi treo bộ gõ lặp lại khó debug nhất |
| 3 | Injection strategy theo app | Quyết định trải nghiệm "mượt" thực tế |
| 4 | Ký code ổn định | Không có thì mọi lần build lại đều mất quyền |
| 5 | Học từ + từ điển cá nhân | Giải quyết 5% cuối cùng của auto-restore |

---

## 12. TÀI LIỆU THAM KHẢO

### Dự án mã nguồn mở nên đọc kỹ trước khi tự làm từ đầu
- **GõViệt** (nguyenrot/goviet): Rust engine + Swift shell CGEventTap, MIT
  license — kiến trúc tham chiếu chính của tài liệu này
- **Gõ Nhanh** (khaphanspace/gonhanh.org): 470+ test, core platform-agnostic,
  auto-restore tiếng Anh mẫu mực
- **VietTelex** (ptrinh/VietTelex): docs/DESIGN.md và MACOS_IME_NOTES.md —
  chi tiết xử lý Secure Input và event tap rất kỹ
- **vkey** (tuanlongsav/vkey): xử lý Secure Input kẹt (Chrome)
- **bamboo-core** (crates.io): engine Rust có sẵn, tái sử dụng được
- **GõKey devlog** (notes.huy.rocks): nhật ký phát triển từ prototype,
  mô tả race condition và cách xử lý
- **IMKSwift** (vChewing/IMKSwift): nếu sau này chuyển sang InputMethodKit

### Bài học từ các bộ gõ hiện có
- EVKey: miễn phí nhưng đóng mã nguồn, vi phạm GPLv3 của UniKey, ngừng
  phát triển 2025 rồi quay lại 11/2026 với bản 6.1.1 (Windows)
- OpenKey: mã nguồn mở GPL nhưng ngừng cập nhật 2022
- XKey/PHTV: mã nguồn mở, tối ưu Apple Silicon, cập nhật liên tục
- Bộ gõ mặc định macOS: gạch chân composition gây xung đột Chromium/Office
