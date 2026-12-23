# Lisp-doi-ti-le-block

Lệnh AutoLISP **BLSCALE** (alias **BLOCKSCALE**): đổi tỉ lệ chèn (Insert scale) của block về giá trị mong muốn (mặc định 1)
mà **hình hiển thị không đổi**. Áp dụng cho mọi block cùng tên trong bản vẽ.

## Tính năng
- Block thường và block có **attribute** (chữ attribute giữ nguyên vị trí, chiều cao, nội dung).
- Block **động** (thử nghiệm): scale trong Block Editor, giữ lại góc xoay / flip / lookup của từng block.
- Tự sửa lệch đơn vị block với bản vẽ (ví dụ block Inches trong bản vẽ mm làm Properties hiện 0,0394).
- Bỏ qua xref, block ẩn danh, block có tỉ lệ X/Y/Z không đều.

## Cách dùng
1. `APPLOAD` nạp `BLSCALE.lsp`.
2. Gõ `BLSCALE`, chọn block, nhập tỉ lệ mong muốn (Enter = 1).
3. Block động: nên thử trên bản sao bản vẽ trước.

## Tự động commit
- Trong các phiên làm việc với Claude, mỗi lần sửa lisp đều được commit và đẩy lên repo này.
- Nếu sửa tay trên máy: chạy `tools/autocommit.ps1` (Windows PowerShell) trong thư mục repo đã clone, script theo dõi file `*.lsp` và tự `git commit` + `git push` mỗi khi lưu.
