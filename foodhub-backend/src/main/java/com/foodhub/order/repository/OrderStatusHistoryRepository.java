package com.foodhub.order.repository;

import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

import com.foodhub.order.entity.OrderStatusHistoryEntity;

public interface OrderStatusHistoryRepository extends JpaRepository<OrderStatusHistoryEntity, UUID> {

	List<OrderStatusHistoryEntity> findByOrderIdOrderByChangedAtAsc(UUID orderId);

}
