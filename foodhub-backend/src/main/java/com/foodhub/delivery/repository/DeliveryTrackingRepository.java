package com.foodhub.delivery.repository;

import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

import com.foodhub.delivery.entity.DeliveryTrackingEntity;

public interface DeliveryTrackingRepository extends JpaRepository<DeliveryTrackingEntity, UUID> {

	List<DeliveryTrackingEntity> findTop50ByDeliveryIdOrderByRecordedAtDesc(UUID deliveryId);

}
