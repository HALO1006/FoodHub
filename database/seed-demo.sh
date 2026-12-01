#!/usr/bin/env bash
# Tạo dữ liệu mẫu qua API để thử FoodHub trên máy cá nhân. Backend phải đang chạy.
# Cách dùng: ADMIN_PASSWORD='mat-khau-admin' bash database/seed-demo.sh
set -euo pipefail

API="${API:-http://localhost:8080/api/v1}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@foodhub.vn}"
: "${ADMIN_PASSWORD:?Hãy đặt ADMIN_PASSWORD}"
DEMO_PASSWORD="${DEMO_PASSWORD:-Demo@12345}"

# call METHOD PATH TOKEN < body; in response, dừng nếu lỗi
call() {
  local auth=() out status
  [ -n "$3" ] && auth=(-H "Authorization: Bearer $3")
  out=$(curl -sS -X "$1" "$API$2" "${auth[@]}" -H 'Content-Type: application/json' --data-binary @- -w '\n%{http_code}')
  status="${out##*$'\n'}"
  out="${out%$'\n'*}"
  if [ "$status" -ge 400 ]; then
    echo "Lỗi $status ở $1 $2: $out" >&2
    return 1
  fi
  printf '%s' "$out"
}

# field NAME: giá trị chuỗi đầu tiên có tên đó
field() { grep -o "\"$1\":\"[^\"]*\"" | head -n 1 | cut -d'"' -f4; }

login() { printf '{"email":"%s","password":"%s"}' "$1" "$2" | call POST /auth/login "" | field accessToken; }

account() { # account EMAIL ROLE NAME
  if ! login "$1" "$DEMO_PASSWORD" 2>/dev/null; then
    printf '{"email":"%s","password":"%s","fullName":"%s","role":"%s"}' "$1" "$DEMO_PASSWORD" "$3" "$2" \
      | call POST /auth/register "" | field accessToken
  fi
}

echo "Đăng nhập admin..."
ADMIN=$(login "$ADMIN_EMAIL" "$ADMIN_PASSWORD")

echo "Tạo tài khoản mẫu..."
CUSTOMER=$(account khach@demo.vn CUSTOMER "Khách Demo")
OWNER=$(account quan@demo.vn RESTAURANT "Chủ Quán Demo")
account shipper@demo.vn SHIPPER "Shipper Demo" >/dev/null

if call GET /restaurant/me "$OWNER" </dev/null >/dev/null 2>&1; then
  echo "Dữ liệu mẫu đã có sẵn."
else
  echo "Tạo nhà hàng và món..."
  RESTAURANT=$(call POST /restaurants "$OWNER" <<'JSON' | field id
{"name":"Phở Thìn Demo","description":"Phở bò nấu theo kiểu Hà Nội","addressLine":"13 Lê Lợi","district":"Quận 1","city":"TP.HCM","latitude":10.7743,"longitude":106.7009}
JSON
  )
  call POST "/admin/restaurants/$RESTAURANT/approve" "$ADMIN" </dev/null >/dev/null

  PRODUCT=$(call POST /restaurant/me/products "$OWNER" <<'JSON' | field id
{"name":"Phở bò tái nạm","description":"Nước dùng ninh xương 24h","basePrice":75000,"salePrice":65000,
 "optionGroups":[{"name":"Size","isRequired":true,"minSelect":1,"maxSelect":1,"options":[{"name":"Vừa"},{"name":"Lớn","extraPrice":10000}]}]}
JSON
  )
  call POST /restaurant/me/products "$OWNER" >/dev/null <<'JSON'
{"name":"Cơm tấm sườn bì chả","description":"Sườn nướng than hoa","basePrice":68000}
JSON
  call POST /restaurant/me/products "$OWNER" >/dev/null <<'JSON'
{"name":"Bún chả","description":"Chả nướng ăn kèm rau sống","basePrice":45000}
JSON

  echo "Tạo voucher..."
  call POST /admin/vouchers "$ADMIN" >/dev/null <<'JSON' || echo "(bỏ qua: voucher đã có)"
{"code":"DEMO25","title":"Giảm 25.000đ cho bạn mới","discountType":"FIXED_AMOUNT","discountValue":25000,"minOrderAmount":60000,"usageLimitPerUser":5,"startAt":"2026-01-01T00:00:00Z","endAt":"2030-01-01T00:00:00Z"}
JSON

  echo "Tạo một đơn hàng mẫu..."
  ADDRESS=$(call POST /users/me/addresses "$CUSTOMER" <<'JSON' | field id
{"recipientName":"Khách Demo","recipientPhone":"0900000000","streetAddress":"2 Nguyễn Huệ","city":"TP.HCM","latitude":10.7736,"longitude":106.7036}
JSON
  )
  OPTION=$(call GET "/products/$PRODUCT" "" </dev/null | grep -o '"options":\[{"id":"[^"]*"' | head -n 1 | cut -d'"' -f6)
  printf '{"productId":"%s","quantity":1,"optionIds":["%s"],"replaceCart":true}' "$PRODUCT" "$OPTION" \
    | call POST /cart/items "$CUSTOMER" >/dev/null
  CODE=$(printf '{"addressId":"%s","paymentMethod":"COD"}' "$ADDRESS" | call POST /orders "$CUSTOMER" | field orderCode)
  echo "Mã đơn mẫu: $CODE"
fi

cat <<INFO

Xong. Đăng nhập trong app (mật khẩu: $DEMO_PASSWORD):
  Khách:    khach@demo.vn
  Nhà hàng: quan@demo.vn
  Shipper:  shipper@demo.vn
INFO
