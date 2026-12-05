package com.techcommerce.order;

import com.techcommerce.auth.UserPrincipal;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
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
@RequestMapping("/orders")
public class CustomerOrderController {

    private final OrderLifecycleService lifecycleService;
    private final OrderStatusHistoryHelper historyHelper;

    public CustomerOrderController(
            OrderLifecycleService lifecycleService,
            OrderStatusHistoryHelper historyHelper
    ) {
        this.lifecycleService = lifecycleService;
        this.historyHelper = historyHelper;
    }

    @GetMapping
    public String myOrders(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(defaultValue = "0") int page,
            Model model
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Page<Order> orders = lifecycleService.listCustomerOrders(principal.getId(), PageRequest.of(Math.max(0, page), 10));
        model.addAttribute("ordersPage", orders);
        return "order/my-orders";
    }

    @GetMapping("/{orderCode}")
    public String orderDetail(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable String orderCode,
            Model model
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Order order = lifecycleService.getCustomerOrder(principal.getId(), orderCode);
        model.addAttribute("order", order);
        model.addAttribute("statusHistory", historyHelper.parseHistory(order.getStatusHistoryJson()));
        return "order/order-detail";
    }

    @PostMapping("/{orderCode}/cancel")
    public String cancelOrder(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable String orderCode,
            @RequestParam(required = false) String reason,
            RedirectAttributes redirectAttributes
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        try {
            lifecycleService.cancelOrderByCustomer(principal, orderCode, reason);
            redirectAttributes.addFlashAttribute("successMessage", "Đã hủy đơn hàng #" + orderCode + " thành công.");
        } catch (IllegalArgumentException | IllegalStateException ex) {
            redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
        }
        return "redirect:/orders/" + orderCode;
    }

    @PostMapping("/{orderCode}/reorder")
    public String reorder(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable String orderCode,
            HttpServletRequest request,
            HttpServletResponse response,
            RedirectAttributes redirectAttributes
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Long storeId = CartController.resolveSelectedStoreId(request);
        OrderLifecycleService.ReorderResult res =
                lifecycleService.reorderToCart(principal, storeId, orderCode, request, response);
        if (res.addedCount() > 0) {
            String msg = "Đã thêm " + res.addedCount() + " sản phẩm từ đơn #" + orderCode + " vào giỏ hàng.";
            if (!res.outOfStockItems().isEmpty()) {
                msg += " Một số sản phẩm đã hết hàng tại chi nhánh đang chọn: " + String.join(", ", res.outOfStockItems());
            }
            redirectAttributes.addFlashAttribute("successMessage", msg);
        } else {
            redirectAttributes.addFlashAttribute("errorMessage",
                    "Tất cả sản phẩm trong đơn #" + orderCode + " hiện đang hết hàng tại chi nhánh đang chọn.");
        }
        return "redirect:/cart";
    }
}
