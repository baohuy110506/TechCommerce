package com.techcommerce.order;

import com.techcommerce.auth.UserPrincipal;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;

import java.util.Map;

@Controller
public class VnPayController {

    private final VnPayService vnPayService;
    private final OrderService orderService;

    public VnPayController(VnPayService vnPayService, OrderService orderService) {
        this.vnPayService = vnPayService;
        this.orderService = orderService;
    }

    @GetMapping("/payments/vnpay/create")
    public String createPayment(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam String orderCode,
            HttpServletRequest request,
            Model model
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        try {
            Order order = orderService.getCustomerOrderByCode(principal.getId(), orderCode);
            String paymentUrl = vnPayService.createPaymentUrl(order, extractClientIp(request));
            return "redirect:" + paymentUrl;
        } catch (IllegalArgumentException | IllegalStateException ex) {
            model.addAttribute("result", new VnPayService.ReturnResult(true, false, orderCode, ex.getMessage()));
            return "order/payment-result";
        }
    }

    @GetMapping("/payments/vnpay/return")
    public String paymentReturn(@RequestParam Map<String, String> params, Model model) {
        VnPayService.ReturnResult result = vnPayService.handleReturn(params);
        model.addAttribute("result", result);
        return "order/payment-result";
    }

    @GetMapping("/api/payments/vnpay/ipn")
    @ResponseBody
    public ResponseEntity<Map<String, String>> ipnGet(@RequestParam Map<String, String> params) {
        return ResponseEntity.ok(vnPayService.processIpn(params));
    }

    @PostMapping("/api/payments/vnpay/ipn")
    @ResponseBody
    public ResponseEntity<Map<String, String>> ipnPost(@RequestParam Map<String, String> params) {
        return ResponseEntity.ok(vnPayService.processIpn(params));
    }

    private static String extractClientIp(HttpServletRequest request) {
        String forwarded = request.getHeader("X-Forwarded-For");
        if (forwarded != null && !forwarded.isBlank()) {
            return forwarded.split(",")[0].trim();
        }
        return request.getRemoteAddr();
    }
}
