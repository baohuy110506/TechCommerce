<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Yêu cầu hoàn trả hàng - TechCommerce</title>
</head>
<body>
<div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-6">
    <div>
        <a href="${pageContext.request.contextPath}/orders" class="text-xs font-semibold text-primary-container hover:underline text-decoration-none">
            ← Quay lại đơn hàng của tôi
        </a>
        <h1 class="text-2xl font-headline font-bold text-on-surface mt-1 mb-0">Yêu cầu hoàn trả hàng (trong 7 ngày)</h1>
    </div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-xl px-4 py-3 bg-tertiary-fixed/40 text-tertiary text-xs font-medium"><c:out value="${successMessage}"/></div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-xl px-4 py-3 bg-error-container text-on-error-container text-xs font-medium"><c:out value="${errorMessage}"/></div>
    </c:if>

    <c:if test="${not empty order}">
        <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
            <div class="flex items-center justify-between border-b border-surface-container-low pb-3">
                <div class="text-sm font-headline font-bold">
                    Đơn hàng <span class="font-mono text-primary">#<c:out value="${order.orderCode}"/></span>
                </div>
                <div class="text-xs font-mono font-bold">
                    Số tiền hoàn dự kiến: <fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫
                </div>
            </div>

            <form action="${pageContext.request.contextPath}/returns/request/${order.orderCode}"
                  method="post" enctype="multipart/form-data" class="space-y-4">
                <c:if test="${not empty _csrf}">
                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                </c:if>
                <div>
                    <label class="block text-xs font-semibold text-on-surface-variant mb-1">Lý do hoàn trả</label>
                    <textarea name="reason" rows="3" required
                              placeholder="Mô tả tình trạng sản phẩm hoặc lý do hoàn trả..."
                              class="w-full p-3 rounded-xl border border-outline-variant text-xs"></textarea>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-on-surface-variant mb-1">Ảnh minh chứng (JPG/PNG/WEBP, tối đa 5MB)</label>
                    <input type="file" name="evidenceImage" accept="image/jpeg,image/png,image/webp"
                           class="w-full text-xs"/>
                </div>
                <button type="submit" class="px-5 py-2.5 rounded-xl bg-primary-container text-on-primary text-xs font-semibold border-0">
                    Gửi yêu cầu hoàn trả
                </button>
            </form>
        </div>
    </c:if>

    <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-3">
        <h2 class="text-base font-headline font-bold text-on-surface mb-0">Lịch sử yêu cầu hoàn trả</h2>
        <c:choose>
            <c:when test="${empty returnsPage.content}">
                <p class="text-xs text-on-surface-variant mb-0">Bạn chưa có yêu cầu hoàn trả nào.</p>
            </c:when>
            <c:otherwise>
                <div class="divide-y divide-surface-container-low">
                    <c:forEach var="r" items="${returnsPage.content}">
                        <div class="py-3 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs">
                            <div>
                                <div class="font-bold">
                                    Đơn <span class="font-mono text-primary">#<c:out value="${r.order.orderCode}"/></span>
                                    · <span class="px-2 py-0.5 rounded-full bg-primary-fixed text-primary text-[11px]"><c:out value="${r.status}"/></span>
                                </div>
                                <div class="text-on-surface-variant mt-0.5"><c:out value="${r.reason}"/></div>
                                <c:if test="${not empty r.staffNote}">
                                    <div class="text-[11px] text-primary mt-0.5">Phản hồi chi nhánh: <c:out value="${r.staffNote}"/></div>
                                </c:if>
                            </div>
                            <div class="font-mono font-bold shrink-0">
                                <fmt:formatNumber value="${r.refundAmount}" type="number" groupingUsed="true"/> ₫
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>
    </div>
</div>
</body>
</html>
