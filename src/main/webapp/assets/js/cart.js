(function () {
    const contextPath = document.body.dataset.contextPath || '';

    function getCsrfHeaders() {
        const tokenMeta = document.querySelector('meta[name="_csrf"]');
        const headerMeta = document.querySelector('meta[name="_csrf_header"]');
        const headers = {};
        if (tokenMeta && headerMeta) {
            headers[headerMeta.getAttribute('content')] = tokenMeta.getAttribute('content');
        }
        return headers;
    }

    function showFeedback(message, isError) {
        const box = document.getElementById('cart-feedback');
        if (!box) return;
        box.textContent = message;
        box.classList.remove('hidden', 'bg-error-container', 'text-on-error-container', 'bg-tertiary-fixed/40', 'text-tertiary');
        if (isError) {
            box.classList.add('bg-error-container', 'text-on-error-container');
        } else {
            box.classList.add('bg-tertiary-fixed/40', 'text-tertiary');
        }
    }

    async function callCartApi(url, method, formParams) {
        const headers = Object.assign({
            'X-Requested-With': 'XMLHttpRequest'
        }, getCsrfHeaders());

        const options = {
            method: method || 'POST',
            headers: headers,
            credentials: 'same-origin'
        };
        if (formParams) {
            headers['Content-Type'] = 'application/x-www-form-urlencoded;charset=UTF-8';
            options.body = new URLSearchParams(formParams).toString();
        }

        const resp = await fetch(contextPath + url, options);
        const data = await resp.json().catch(() => ({}));
        if (!resp.ok) {
            showFeedback(data.error || 'Không thể cập nhật giỏ hàng.', true);
            return;
        }
        window.location.reload();
    }

    document.addEventListener('click', function (e) {
        const decBtn = e.target.closest('.js-qty-dec');
        if (decBtn) {
            const variantId = decBtn.dataset.variantId;
            const nextQty = parseInt(decBtn.dataset.nextQty, 10);
            if (nextQty <= 0) {
                callCartApi('/api/cart/items/' + variantId + '/remove', 'POST');
            } else {
                callCartApi('/api/cart/items/' + variantId + '/quantity', 'POST', { quantity: String(nextQty) });
            }
            return;
        }

        const incBtn = e.target.closest('.js-qty-inc');
        if (incBtn) {
            const variantId = incBtn.dataset.variantId;
            const nextQty = parseInt(incBtn.dataset.nextQty, 10);
            callCartApi('/api/cart/items/' + variantId + '/quantity', 'POST', { quantity: String(nextQty) });
            return;
        }

        const removeBtn = e.target.closest('.js-remove-item');
        if (removeBtn) {
            const variantId = removeBtn.dataset.variantId;
            callCartApi('/api/cart/items/' + variantId + '/remove', 'POST');
            return;
        }

        const saveBtn = e.target.closest('.js-save-later');
        if (saveBtn) {
            const variantId = saveBtn.dataset.variantId;
            callCartApi('/api/cart/items/' + variantId + '/save-for-later', 'POST');
            return;
        }

        const moveBtn = e.target.closest('.js-move-to-cart');
        if (moveBtn) {
            const variantId = moveBtn.dataset.variantId;
            callCartApi('/api/cart/items/' + variantId + '/move-to-cart', 'POST');
        }
    });

    document.addEventListener('change', function (e) {
        const qtyInput = e.target.closest('.js-qty-input');
        if (!qtyInput) return;
        const variantId = qtyInput.dataset.variantId;
        const qty = parseInt(qtyInput.value, 10);
        if (!Number.isFinite(qty) || qty <= 0) {
            callCartApi('/api/cart/items/' + variantId + '/remove', 'POST');
        } else {
            callCartApi('/api/cart/items/' + variantId + '/quantity', 'POST', { quantity: String(qty) });
        }
    });
})();
