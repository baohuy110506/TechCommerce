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
@RequestMapping("/admin/returns")
public class AdminReturnController {

    private final ReturnRequestService returnRequestService;
    private final StoreService storeService;

    public AdminReturnController(ReturnRequestService returnRequestService, StoreService storeService) {
        this.returnRequestService = returnRequestService;
        this.storeService = storeService;
    }

    @GetMapping
    public String listReturns(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(required = false) Long storeId,
            @RequestParam(required = false) String status,
            @RequestParam(defaultValue = "0") int page,
            Model model
    ) {
        Page<ReturnRequest> returnsPage = returnRequestService.listAdminReturns(
                principal, storeId, status, PageRequest.of(Math.max(0, page), 15));
        model.addAttribute("returnsPage", returnsPage);
        model.addAttribute("stores", storeService.findAllStores());
        model.addAttribute("selectedStoreId", storeId);
        model.addAttribute("selectedStatus", status);
        return "admin/orders/returns";
    }

    @PostMapping("/{id}/process")
    public String processReturn(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long id,
            @RequestParam String nextStatus,
            @RequestParam(defaultValue = "false") boolean restockInventory,
            @RequestParam(required = false) String staffNote,
            RedirectAttributes redirectAttributes
    ) {
        try {
            ReturnRequest updated = returnRequestService.processReturnRequest(
                    principal, id, nextStatus, restockInventory, staffNote);
            redirectAttributes.addFlashAttribute("successMessage",
                    "Đã cập nhật yêu cầu hoàn trả #" + updated.getId() + " sang " + updated.getStatus() + ".");
        } catch (IllegalArgumentException | IllegalStateException ex) {
            redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
        }
        return "redirect:/admin/returns";
    }
}
