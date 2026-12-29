package com.foodhub.seed;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;

/** The sample restaurants. Names are made up; photos are free-licensed files on Wikimedia Commons. */
final class SampleMenu {

	record Dish(String name, String description, int price, Integer salePrice) {
	}

	record Restaurant(
			String category,
			String name,
			String description,
			String addressLine,
			String ward,
			String district,
			double latitude,
			double longitude,
			String photo,
			List<Dish> dishes
	) {
	}

	record Place(String label, String street, String ward, String district, double latitude, double longitude) {
	}

	static final String CITY = "TP. Hồ Chí Minh";

	static final List<Restaurant> RESTAURANTS = List.of(
			new Restaurant("Phở", "Phở Bà Hai", "Nước dùng hầm xương bò 12 tiếng, bánh phở tươi mỗi ngày.",
					"120 Pasteur", "Phường Bến Nghé", "Quận 1", 10.7789, 106.6990, commons("Pho-Beef-Noodles-2008.jpg"),
					List.of(
							new Dish("Phở tái", "Thịt bò tái mềm, hành lá và ngò gai", 60000, null),
							new Dish("Phở tái nạm gầu", "Đủ tái, nạm và gầu giòn", 75000, 69000),
							new Dish("Phở gà", "Gà ta xé, nước dùng trong", 58000, null),
							new Dish("Phở đặc biệt", "Tô lớn đủ các loại thịt và bò viên", 90000, null),
							new Dish("Quẩy giòn", "Một phần 3 cái", 12000, null))),
			new Restaurant("Cơm", "Cơm Tấm Cô Ba", "Sườn nướng than, nước mắm pha theo kiểu Sài Gòn.",
					"45 Nguyễn Trãi", "Phường Bến Thành", "Quận 1", 10.7702, 106.6912, commons("Com-Tam-2008.jpg"),
					List.of(
							new Dish("Cơm tấm sườn", "Sườn cốt lết nướng than", 55000, null),
							new Dish("Cơm tấm sườn bì chả", "Sườn, bì và chả trứng", 69000, 62000),
							new Dish("Cơm gà nướng", "Đùi gà nướng mật ong", 62000, null),
							new Dish("Canh khổ qua", "Khổ qua nhồi thịt", 25000, null))),
			new Restaurant("Bún", "Bún Bò O Lan", "Bún bò nấu theo vị Huế, sả và mắm ruốc.",
					"88 Võ Văn Tần", "Phường 6", "Quận 3", 10.7756, 106.6893,
					commons("Bún bò huê - Dakao Hoang.jpg"),
					List.of(
							new Dish("Bún bò", "Thịt bắp và chả cua", 59000, null),
							new Dish("Bún bò giò heo", "Thêm khoanh giò heo", 72000, null),
							new Dish("Bún thịt nướng", "Thịt nướng, chả giò, đậu phộng", 55000, 49000),
							new Dish("Chả cua thêm", "Một phần 2 viên", 18000, null))),
			new Restaurant("Trà sữa", "Trà Sữa Mây", "Trà ủ lạnh, trân châu nấu trong ngày.",
					"210 Điện Biên Phủ", "Phường 17", "Quận Bình Thạnh", 10.7993, 106.7117,
					commons("Fresh Milk Tea 3.jpg"),
					List.of(
							new Dish("Trà sữa trân châu", "Trà đen, sữa tươi và trân châu đen", 45000, 39000),
							new Dish("Trà sữa ô long", "Ô long rang, ít ngọt", 48000, null),
							new Dish("Trà đào cam sả", "Đào miếng, cam tươi", 45000, null),
							new Dish("Sữa tươi đường đen", "Không có trà, hợp với trẻ em", 50000, null))),
			new Restaurant("Bánh mì", "Bánh Mì Góc Phố", "Bánh mì nóng giòn, thịt nướng tại chỗ.",
					"15 Phan Xích Long", "Phường 2", "Quận Phú Nhuận", 10.7985, 106.6890,
					commons("Bánh mì thịt nướng.png"),
					List.of(
							new Dish("Bánh mì thịt nướng", "Thịt nướng, đồ chua, rau thơm", 32000, null),
							new Dish("Bánh mì đặc biệt", "Pa tê, chả lụa, thịt nguội", 38000, 35000),
							new Dish("Bánh mì ốp la", "Hai trứng, xúc xích", 35000, null),
							new Dish("Cà phê sữa đá", "Cà phê phin", 25000, null))),
			new Restaurant("Tráng miệng", "Chè Ngọt Lành", "Chè nấu mỗi sáng, nước cốt dừa tươi.",
					"302 Cách Mạng Tháng Tám", "Phường 10", "Quận 3", 10.7817, 106.6717,
					commons("Vietblackeyedpeas.jpg"),
					List.of(
							new Dish("Chè đậu trắng", "Đậu trắng, nếp và nước cốt dừa", 22000, null),
							new Dish("Chè ba màu", "Đậu đỏ, đậu xanh, thạch lá dứa", 28000, 25000),
							new Dish("Sữa chua nếp cẩm", "Sữa chua nhà làm", 25000, null),
							new Dish("Bánh flan", "Một phần 2 cái", 20000, null))));

	static final Restaurant PENDING_RESTAURANT = new Restaurant("Cơm", "Quán Chay An Nhiên",
			"Món chay nấu trong ngày, không bột ngọt.", "60 Nguyễn Đình Chiểu", "Phường Đa Kao", "Quận 1",
			10.7886, 106.7003, commons("Com-Tam-2008.jpg"), List.of());

	static final List<Place> CUSTOMER_PLACES = List.of(
			new Place("Nhà", "268 Lý Thường Kiệt", "Phường 14", "Quận 10", 10.7726, 106.6578),
			new Place("Công ty", "2 Hải Triều", "Phường Bến Nghé", "Quận 1", 10.7717, 106.7044),
			new Place("Nhà bạn", "720A Điện Biên Phủ", "Phường 22", "Quận Bình Thạnh", 10.7950, 106.7219));

	private SampleMenu() {
	}

	/** Commons redirects this address to the file, scaled to the given width. */
	private static String commons(String file) {
		return "https://commons.wikimedia.org/wiki/Special:FilePath/"
				+ URLEncoder.encode(file, StandardCharsets.UTF_8).replace("+", "%20") + "?width=640";
	}

}
