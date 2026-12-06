<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Yêu cầu hoàn trả hàng - TechCommerce</title>
</head>
<body>
<div class="max-w-4xl mx-auto px-4 sm:px-6 py-8 space-y-6">
    <div class="pb-4 border-b border-slate-200">
        <a href="${pageContext.request.contextPath}/orders" class="text-xs font-label font-semibold text-[#3b82f6] hover:underline text-decoration-none">
            ← Quay lại đơn hàng của tôi
        </a>
        <h1 class="text-2xl font-headline font-bold text-[#191c1e] mt-1 mb-0">Yêu cầu hoàn trả hàng (trong 7 ngày)</h1>
    </div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#f0fdfa] border border-[#99f6e4] text-[#0f766e] text-xs font-medium"><c:out value="${successMessage}"/></div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#fef2f2] border border-[#fecaca] text-[#ba1a1a] text-xs font-medium"><c:out value="${errorMessage}"/></div>
    </c:if>

    <c:if test="${not empty order}">
        <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-4">
            <div class="flex items-center justify-between border-b border-slate-200 pb-3">
                <div class="text-sm font-headline font-semibold text-[#191c1e]">
                    Đơn hàng <span class="font-mono tabular-nums text-[#3b82f6]">#<c:out value="${order.orderCode}"/></span>
                </div>
                <div class="text-xs font-mono tabular-nums font-bold text-[#191c1e]">
                    Hoàn dự kiến: <fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫
                </div>
            </div>

            <form action="${pageContext.request.contextPath}/returns/request/${order.orderCode}"
                  method="post" enctype="multipart/form-data" class="space-y-4">
                <c:if test="${not empty _csrf}">
                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                </c:if>
                <div>
                    <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Lý do hoàn trả</label>
                    <textarea name="reason" rows="3" required
                              placeholder="Mô tả tình trạng sản phẩm hoặc lý do hoàn trả..."
                              class="w-full p-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"></textarea>
                </div>
                <div>
                    <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Ảnh minh chứng (JPG/PNG/WEBP, tối đa 5MB)</label>
                    <input type="file" name="evidenceImage" accept="image/jpeg,image/png,image/webp"
                           class="w-full text-xs text-[#424754]"/>
                </div>
                <button type="submit" class="px-5 py-2.5 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">
                    Gửi yêu cầu hoàn trả
                </button>
            </form>
        </div>
    </c:if>

    <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3">
        <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Lịch sử yêu cầu hoàn trả</h2>
        <c:choose>
            <c:when test="${empty returnsPage.content}">
                <p class="text-xs text-[#424754] mb-0">Bạn chưa có yêu cầu hoàn trả nào.</p>
            </c:when>
            <c:otherwise>
                <div class="divide-y divide-slate-200">
                    <c:forEach var="r" items="${returnsPage.content}">
                        <div class="py-3 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs">
                            <div>
                                <div class="font-semibold text-[#191c1e]">
                                    Đơn <span class="font-mono tabular-nums text-[#3b82f6]">#<c:out value="${r.order.orderCode}"/></span>
                                    · <span class="px-2 py-0.5 rounded-full text-[11px] font-label font-semibold
                                        ${r.status == 'COMPLETED' ? 'bg-[#ccfbf1] text-[#0f766e]' : (r.status == 'REJECTED' ? 'bg-[#fef2f2] text-[#ba1a1a]' : 'bg-[#eff6ff] text-[#3b82f6]')}">
                                        <c:out value="${r.status}"/>
                                    </span>
                                </div>
                                <div class="text-[#424754] mt-0.5"><c:out value="${r.reason}"/></div>
                                <c:if test="${not empty r.staffNote}">
                                    <div class="text-[11px] text-[#3b82f6] mt-0.5">Phản hồi: <c:out value="${r.staffNote}"/></div>
                                </c:if>
                            </div>
                            <div class="font-mono tabular-nums font-bold text-[#191c1e] shrink-0">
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
