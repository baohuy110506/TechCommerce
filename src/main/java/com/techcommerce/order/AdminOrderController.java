package com.techcommerce.order;

import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.store.StoreService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/admin/orders")
public class AdminOrderController {

    private final OrderLifecycleService lifecycleService;
    private final OrderStatusHistoryHelper historyHelper;
    private final StoreService storeService;

    public AdminOrderController(
            OrderLifecycleService lifecycleService,
            OrderStatusHistoryHelper historyHelper,
            StoreService storeService
    ) {
        this.lifecycleService = lifecycleService;
        this.historyHelper = historyHelper;
        this.storeService = storeService;
    }

    @GetMapping
    public String listOrders(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(required = false) Long storeId,
            @RequestParam(required = false) String status,
            @RequestParam(defaultValue = "0") int page,
            Model model
    ) {
        Page<Order> orders = lifecycleService.listAdminOrders(
                principal, storeId, status, PageRequest.of(Math.max(0, page), 15));
        model.addAttribute("ordersPage", orders);
        model.addAttribute("stores", storeService.findAllStores());
        model.addAttribute("selectedStoreId", storeId);
        model.addAttribute("selectedStatus", status);
        return "admin/orders/list";
    }

    @GetMapping("/{id}")
    public String orderDetail(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long id,
            Model model
    ) {
        Order order = lifecycleService.getAdminOrder(principal, id);
        model.addAttribute("order", order);
        model.addAttribute("statusHistory", historyHelper.parseHistory(order.getStatusHistoryJson()));
        model.addAttribute("allowedNextStatuses", lifecycleService.getAllowedNextStatuses(order));
        return "admin/orders/detail";
    }

    @PostMapping("/{id}/status")
    public String updateStatus(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long id,
            @RequestParam String nextStatus,
            @RequestParam(required = false) String note,
            RedirectAttributes redirectAttributes
    ) {
        try {
            Order updated = lifecycleService.updateOrderStatus(principal, id, nextStatus, note);
            redirectAttributes.addFlashAttribute("successMessage",
                    "Đã cập nhật trạng thái đơn #" + updated.getOrderCode() + " thành " + updated.getOrderStatus() + ".");
        } catch (IllegalArgumentException | IllegalStateException ex) {
            redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
        }
        return "redirect:/admin/orders/" + id;
    }
}
