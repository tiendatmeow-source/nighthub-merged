# NightHub Merged (Luau)

Repository lưu trữ bản gộp duy nhất các file script Lua từ `nighthub_source_complete.zip`.

## Nội dung repository

| File | Mô tả |
|---|---|
| `NightHub_Merged.lua` | File Luau duy nhất đã gộp toàn bộ 5 script Lua gốc theo cấu trúc lazy module |
| `05_WeaponData.json` | File dữ liệu JSON weapon tiers / weights / stats (tách từ archive gốc) |
| `nighthub_source_complete.zip` | Bản nén gốc tải về |

## Cấu trúc `NightHub_Merged.lua`

Mỗi file script gốc được đóng gói trong closure `function(...)` riêng biệt (lazy-load + cache multi-return):

1. **`Modules.UILibrary`** (`03_uilibrary.lua`, `L00085–L02717`) — Hoàn chỉnh (`NightZ` UI Library).
2. **`Modules.AuthStub`** (`04_auth_stub.lua`, `L02719–L02736`) — Entry stub, trả về `(Entry, SessionMeta)`.
3. **`Modules.Loader`** (`01_loader.lua`, `L02738–L02784`) — Remote loader (đã tách auto-run ra Section 6).
4. **`Modules.BloxFruitsDeobf`** (`02_BloxFruits_deobfuscated.lua`, `L02786–L07171`) — Bản dump Luraph v15.2 chưa hoàn chỉnh (không tự chạy).
5. **`Modules.BloxFruitsPartialTrace`** (`02b_BloxFruits_partial_trace.lua`, `L07173–L12786`) — Bản trace Luraph v15.2 chưa hoàn chỉnh (không tự chạy).
6. **Section 6 — Runtime / Bootstrap** (`L12788–L12971`) — `createInterfaceAdapter` (nối `createWindow`/`createPage` ↔ `CreateWindow`/`AddTab`), API `NightHub.*` và `return NightHub` duy nhất ở EOF.

> `NightHub_Combined.lua` trong file ZIP gốc trùng khớp 100% nguyên văn 5 file trên nên không gộp trùng.

## Cách sử dụng

Chỉnh `BUNDLE_CONFIG.Mode` ở đầu file `NightHub_Merged.lua`:

- `"library"` *(mặc định)*: Chỉ trả về bảng `NightHub` (`GetUILibrary`, `GetAuthStub`, `GetLoader`, `StartUI`, `StartLoader`, `Manifest`).
- `"ui"`: Mở giao diện `NightZ` qua `AuthStub` + interface adapter.
- `"loader"`: Chạy `LoaderUtility.Run()` gốc từ `01_loader.lua`.

## Lưu ý

- Hai module `02_BloxFruits_deobfuscated.lua` và `02b_BloxFruits_partial_trace.lua` là dump giải mã dở dang (thiếu `luraph_runtime*`, upvalues, có `error("devirt: ...")` và vòng lặp `while true do`), được giữ nguyên văn ở dạng lazy closure để đối chiếu và không thể chạy trực tiếp.
