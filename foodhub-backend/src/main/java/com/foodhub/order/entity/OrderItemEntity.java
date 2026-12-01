package com.foodhub.order.entity;

import java.math.BigDecimal;
import java.util.UUID;

import org.hibernate.annotations.ColumnTransformer;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "order_items")
@Getter
@Setter
@NoArgsConstructor
public class OrderItemEntity {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "order_id", nullable = false)
	private OrderEntity order;

	/** Plain id: the product may be deleted later, the rest of this row is a snapshot. */
	@Column(name = "product_id")
	private UUID productId;

	@Column(name = "product_name", nullable = false, length = 200)
	private String productName;

	@Column(name = "product_image_url", columnDefinition = "TEXT")
	private String productImageUrl;

	@Column(name = "unit_price", nullable = false, precision = 12, scale = 2)
	private BigDecimal unitPrice;

	@Column(name = "options_price", nullable = false, precision = 12, scale = 2)
	private BigDecimal optionsPrice = BigDecimal.ZERO;

	@Column(name = "selected_options_snapshot", nullable = false, columnDefinition = "JSONB")
	@ColumnTransformer(write = "cast(? as jsonb)")
	private String selectedOptionsSnapshot = "[]";

	@Column(nullable = false)
	private int quantity;

	@Column(name = "line_total", nullable = false, precision = 12, scale = 2)
	private BigDecimal lineTotal;

	@Column(columnDefinition = "TEXT")
	private String note;

}
