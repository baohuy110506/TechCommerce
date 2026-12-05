package com.techcommerce.order;

import com.techcommerce.auth.UserPrincipal;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/returns")
public class ReturnRequestController {

    private final ReturnRequestService returnRequestService;
    private final OrderLifecycleService lifecycleService;

    public ReturnRequestController(
            ReturnRequestService returnRequestService,
            OrderLifecycleService lifecycleService
    ) {
        this.returnRequestService = returnRequestService;
        this.lifecycleService = lifecycleService;
    }

    @GetMapping
    public String myReturns(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(defaultValue = "0") int page,
            Model model
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        model.addAttribute("returnsPage",
                returnRequestService.listCustomerReturns(principal.getId(), PageRequest.of(Math.max(0, page), 10)));
        return "order/return-form";
    }

    @GetMapping("/request/{orderCode}")
    public String returnForm(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable String orderCode,
            Model model
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Order order = lifecycleService.getCustomerOrder(principal.getId(), orderCode);
        model.addAttribute("order", order);
        model.addAttribute("returnsPage",
                returnRequestService.listCustomerReturns(principal.getId(), PageRequest.of(0, 10)));
        return "order/return-form";
    }

    @PostMapping("/request/{orderCode}")
    public String submitReturn(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable String orderCode,
            @RequestParam String reason,
            @RequestParam(required = false) MultipartFile evidenceImage,
            RedirectAttributes redirectAttributes
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        try {
            returnRequestService.submitReturnRequest(principal, orderCode, reason, evidenceImage);
            redirectAttributes.addFlashAttribute("successMessage",
                    "Đã gửi yêu cầu hoàn trả cho đơn #" + orderCode + ". Chi nhánh sẽ phản hồi sớm nhất.");
            return "redirect:/orders/" + orderCode;
        } catch (IllegalArgumentException | IllegalStateException ex) {
            redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
            return "redirect:/returns/request/" + orderCode;
        }
    }
}
