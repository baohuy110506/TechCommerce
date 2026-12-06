<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Kết quả thanh toán VNPay - TechCommerce</title>
</head>
<body>
<div class="max-w-xl mx-auto px-4 sm:px-6 py-12">
    <div class="p-8 rounded-lg bg-white border border-slate-200 text-center space-y-5">
        <c:choose>
            <c:when test="${result.success}">
                <div class="w-14 h-14 rounded-full bg-[#ccfbf1] text-[#0f766e] flex items-center justify-center mx-auto">
                    <span class="material-symbols-outlined text-[30px]">verified</span>
                </div>
                <h1 class="text-2xl font-headline font-bold text-[#191c1e] mb-0">Thanh toán thành công</h1>
            </c:when>
            <c:otherwise>
                <div class="w-14 h-14 rounded-full bg-[#fef2f2] text-[#ba1a1a] flex items-center justify-center mx-auto">
                    <span class="material-symbols-outlined text-[30px]">error</span>
                </div>
                <h1 class="text-2xl font-headline font-bold text-[#191c1e] mb-0">Thanh toán chưa hoàn tất</h1>
            </c:otherwise>
        </c:choose>

        <p class="text-xs text-[#424754] mb-0"><c:out value="${result.message}"/></p>

        <div class="flex flex-wrap justify-center gap-3 pt-1">
            <c:if test="${not empty result.orderCode}">
                <a href="${pageContext.request.contextPath}/orders/${result.orderCode}"
                   class="px-5 py-2.5 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold text-decoration-none">
                    Xem chi tiết đơn hàng
                </a>
            </c:if>
            <a href="${pageContext.request.contextPath}/products"
               class="px-5 py-2.5 rounded-lg border border-slate-200 bg-white hover:bg-slate-50 text-[#191c1e] text-xs font-label font-semibold text-decoration-none">
                Quay về trang sản phẩm
            </a>
        </div>
    </div>
</div>
</body>
</html>
