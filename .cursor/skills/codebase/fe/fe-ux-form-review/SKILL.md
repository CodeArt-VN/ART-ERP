---
name: fe-ux-form-review
description: >-
  Reviews an ART-ERP form as an end user. Use when asked whether a form is usable in real work.
paths:
  - ART-ERP-FE/**
---

# FE UX form review

Đóng vai người dùng cuối. Không đánh giá bằng code đã gắn control. Nếu cần mở màn hình, hình thật, hoặc trình duyệt thì hỏi anh trước. Không tự mở browser. Khi được phép, làm đúng việc người dùng làm, rồi kết luận form có xài được hay không.

`fe-pm-ui-acceptance` là cổng nội bộ trước khi gọi màn hình xong. Skill này là đánh giá người dùng: khách có hoàn thành việc hay không.

## Khi nào dùng

- Chủ nhân yêu cầu đánh giá form, UX form, hoặc “form có xài được thực tế không”.
- Sau khi sửa form hợp đồng CRM hoặc form mẫu hợp đồng, trước khi báo kết quả.
- Lần sau gặp form khác cũng chạy cùng cách này.

## Cách đánh giá

1. Nếu cần xem màn hình thật: hỏi anh trước. Không tự mở browser. Khi anh cho phép, đi từ danh sách, tạo mới, mở lại bản đã lưu, sửa, xem. Không kết luận từ HTML hay TypeScript nếu đã được xem màn hình.
2. Làm việc bằng mắt người dùng: nhãn, nút, tab, chỗ nhập, thông báo. Không dùng tên field nội bộ khi nói với người dùng; có thể ghi tên field khi chỉ ra chỗ hỏng cho người sửa.
3. Với mỗi form, trả lời đủ:
   - Việc chính của form là gì, và người dùng có làm xong việc đó không.
   - Các trường quan trọng có chỗ nhập, sửa, và xem lại không. Với hợp đồng: nội dung hợp đồng, điều khoản, thành tiền, liên hệ, và các mốc ngày / số khách nếu form đang làm hợp đồng tiệc.
   - Luồng có tự nhiên không: mở ra có thấy việc chính không, hay bị đưa sang cài đặt / metadata.
   - Có chỗ nào bị ẩn, phải đoán, hoặc khó tìm không.
   - Tạo, sửa, xem có đi trọn quy trình không. Bản đã khóa phải xem được và phải hiểu vì sao không sửa được.
4. Nếu không ai xài được: chỉ rõ điểm hỏng, hậu quả với người dùng, và cách sửa. Không dừng ở “cần cải thiện”.
5. Kết luận một trong ba: **xài được**, **xài được nhưng còn điểm cản**, **không xài được**.

## Không được

- Không chấm đạt chỉ vì control đã có trên form.
- Không bỏ qua nhãn tiếng Anh trên màn tiếng Việt, vùng nhập quá thấp, hoặc nội dung chỉ hiện sau khi tự mò tab.
- Không tạo job PM mới chỉ để đánh giá, trừ khi chủ nhân yêu cầu.
- Không gọi form là xong khi kết luận là không xài được.

## Mẫu báo cáo

```markdown
## [Tên form] — [xài được | xài được nhưng còn điểm cản | không xài được]

Việc người dùng cần làm: …
Đã thử: tạo / sửa / xem, URL …

### Làm được
- …

### Điểm hỏng
- Chỗ nào: …
- Người dùng gặp gì: …
- Cách sửa: …

### Kết luận
…
```
