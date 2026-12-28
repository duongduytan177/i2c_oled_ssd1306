# I2C điều khiển OLED SSD1306 hiển thị đồ hoạ (VHDL)

Điều khiển màn hình OLED SSD1306 128×64 qua I2C bằng FPGA, viết hoàn toàn bằng VHDL. Gõ chữ từ máy tính (PuTTY qua UART), chữ hiện lên OLED theo kiểu máy đánh chữ.

## Tính năng

- I2C master tự thiết kế, ~400 kHz (`CLK_HZ` / `I2C_HZ` chỉnh được)
- Tự khởi tạo SSD1306 (31 byte lệnh), liên tục gửi khung hình 1024 byte
- 4 dòng × 16 ký tự, chữ 8×16 (phông 8×8 nhân đôi chiều dọc), ASCII 0x20–0x7E
- Nhập chữ qua UART 115200 8N1: Enter, Backspace, Ctrl+L (xoá màn hình), con trỏ `_`

## Phần cứng

- Kit **Arty A7-35T** (`xc7a35ticsg324-1L`), clock 100 MHz
- Module OLED SSD1306 giao tiếp I2C, địa chỉ `0x3C`

| Tín hiệu | Chân FPGA | Ghi chú |
|---|---|---|
| `clk` | E3 | 100 MHz |
| `btn_rst` | D9 | BTN0, reset |
| `scl` | G13 | Pmod JA chân 1 |
| `sda` | B11 | Pmod JA chân 2 |
| `uart_rxd` | A9 | USB-UART, PC → FPGA |
| `led[0]` | H5 | LD4, nhấp nháy khi gửi khung hình |
| `led[1]` | J5 | LD5, sáng khi OLED không ACK |

Nối OLED: SCL → JA1, SDA → JA2, GND → JA5, VCC → JA6 (3V3).

## Cấu trúc

```
PC (PuTTY) → uart_rx → text_term → text_writer (+ font_rom) → framebuffer → oled_ctrl → i2c_master → OLED
```

| File | Vai trò |
|---|---|
| `oled_top.vhd` | Module đỉnh, nối các module, chân ba trạng thái, LED |
| `i2c_master.vhd` | Tạo SCL/SDA (START, WRITE, STOP, ACK) |
| `oled_ctrl.vhd` | Khởi tạo SSD1306, gửi khung hình liên tục |
| `framebuffer.vhd` | RAM 1024×8 (8 page × 128 cột) |
| `font_rom.vhd` | ROM phông chữ 128 ký tự × 8 cột |
| `text_writer.vhd` | Văn bản → pixel, ghi vào framebuffer |
| `text_term.vhd` | Bộ nhớ văn bản 64 ký tự, xử lý phím, con trỏ |
| `uart_rx.vhd` | Nhận UART |
| `*.xdc` | Ràng buộc chân |

## Build và chạy

1. Tạo project Vivado, chọn chip `xc7a35ticsg324-1L`.
2. Thêm toàn bộ file `.vhd` và file `.xdc`, đặt `oled_top` làm top.
3. Generate Bitstream, nạp bằng Hardware Manager.
4. Mở PuTTY: **Serial**, cổng COM của kit, **115200**, 8N1, Flow control **None**.
5. Gõ chữ trong PuTTY, chữ hiện trên OLED.

## Phím điều khiển

| Phím | Tác dụng |
|---|---|
| Ký tự in được | Ghi tại con trỏ, hết dòng tự xuống dòng |
| Enter | Xuống dòng |
| Backspace | Xoá ký tự trước |
| Ctrl+L | Xoá toàn màn hình |

Báo cáo và video demo : https://drive.google.com/drive/folders/1_r_GlaCO6P2_O_9nrzvyCGl6VkxFKNp_?usp=sharing
