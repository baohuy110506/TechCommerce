<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Kết quả thanh toán VNPay - TechCommerce</title>
</head>
<body>
<div class="max-w-2xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
    <div class="p-8 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high text-center space-y-5">
        <c:choose>
            <c:when test="${result.success}">
                <div class="w-16 h-16 rounded-full bg-tertiary-fixed/40 text-tertiary flex items-center justify-center mx-auto">
                    <span class="material-symbols-outlined text-[34px]">verified</span>
                </div>
                <h1 class="text-2xl font-headline font-bold text-on-surface mb-0">Thanh toán thành công!</h1>
            </c:when>
            <c:otherwise>
                <div class="w-16 h-16 rounded-full bg-error-container text-on-error-container flex items-center justify-center mx-auto">
                    <span class="material-symbols-outlined text-[34px]">error</span>
                </div>
                <h1 class="text-2xl font-headline font-bold text-on-surface mb-0">Thanh toán chưa hoàn tất</h1>
            </c:otherwise>
        </c:choose>

        <p class="text-xs text-on-surface-variant mb-0"><c:out value="${result.message}"/></p>

        <div class="flex flex-wrap justify-center gap-3 pt-2">
            <c:if test="${not empty result.orderCode}">
                <a href="${pageContext.request.contextPath}/orders/${result.orderCode}"
                   class="px-5 py-2.5 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold text-decoration-none">
                    Xem chi tiết đơn hàng
                </a>
            </c:if>
            <a href="${pageContext.request.contextPath}/products"
               class="px-5 py-2.5 rounded-xl bg-surface-container hover:bg-surface-container-high text-on-surface text-xs font-semibold text-decoration-none">
                Quay về trang sản phẩm
            </a>
        </div>
    </div>
</div>
</body>
</html>
