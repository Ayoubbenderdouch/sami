// Main App Data
function appData() {
    return {
        // State
        user: null,
        products: [],
        categories: [],
        cart: [],
        currentLanguage: 'en',
        currentCurrency: 'USD',
        exchangeRates: {},
        mobileMenuOpen: false,
        loading: false,

        // Initialize App
        async init() {
            // Load preferences from localStorage
            this.currentLanguage = localStorage.getItem('language') || APP_CONFIG.defaultLanguage;
            this.currentCurrency = localStorage.getItem('currency') || APP_CONFIG.defaultCurrency;

            // Load cart from localStorage
            const savedCart = localStorage.getItem('cart');
            if (savedCart) {
                this.cart = JSON.parse(savedCart);
            }

            // Load exchange rates
            await this.loadExchangeRates();

            // Check authentication
            await this.checkAuth();

            // Load initial data
            await this.loadProducts();
            await this.loadCategories();

            // Setup auth listener
            auth.onAuthStateChange((event, session) => {
                if (session?.user) {
                    this.user = session.user;
                } else {
                    this.user = null;
                }
            });
        },

        // Authentication
        async checkAuth() {
            this.user = await auth.getCurrentUser();
        },

        async logout() {
            try {
                await auth.signOut();
                this.user = null;
                window.location.href = 'index.html';
            } catch (error) {
                console.error('Logout error:', error);
                this.showNotification('Error logging out', 'error');
            }
        },

        // Products
        async loadProducts(filters = {}) {
            this.loading = true;
            try {
                // Load popular products for homepage (limit 8)
                if (!filters.limit) {
                    filters.limit = 8;
                }
                this.products = await db.getProducts(filters);
            } catch (error) {
                console.error('Error loading products:', error);
            } finally {
                this.loading = false;
            }
        },

        async loadCategories() {
            try {
                this.categories = await db.getCategories();
            } catch (error) {
                console.error('Error loading categories:', error);
            }
        },

        // Language
        changeLanguage(lang) {
            this.currentLanguage = lang;
            localStorage.setItem('language', lang);

            // Update document direction for Arabic
            if (lang === 'ar') {
                document.documentElement.dir = 'rtl';
            } else {
                document.documentElement.dir = 'ltr';
            }

            // Reload page to apply translations
            window.location.reload();
        },

        t(key) {
            return getTranslation(this.currentLanguage, key);
        },

        // Currency
        async loadExchangeRates() {
            try {
                // Try to load from localStorage cache
                const cached = localStorage.getItem('exchangeRates');
                const cacheTime = localStorage.getItem('exchangeRatesTime');

                if (cached && cacheTime) {
                    const hoursSinceCache = (Date.now() - parseInt(cacheTime)) / (1000 * 60 * 60);

                    // Use cache if less than 1 hour old
                    if (hoursSinceCache < 1) {
                        this.exchangeRates = JSON.parse(cached);
                        return;
                    }
                }

                // Fetch fresh rates
                const response = await fetch(EXCHANGE_RATE_API_URL);
                const data = await response.json();

                this.exchangeRates = data.rates;

                // Cache the rates
                localStorage.setItem('exchangeRates', JSON.stringify(data.rates));
                localStorage.setItem('exchangeRatesTime', Date.now().toString());
            } catch (error) {
                console.error('Error loading exchange rates:', error);

                // Fallback rates
                this.exchangeRates = {
                    USD: 1,
                    EUR: 0.92,
                    GBP: 0.79,
                    AED: 3.67,
                    SAR: 3.75,
                    EGP: 30.90,
                    JPY: 149.50,
                    CAD: 1.36,
                    AUD: 1.53
                };
            }
        },

        changeCurrency(currency) {
            this.currentCurrency = currency;
            localStorage.setItem('currency', currency);
        },

        convertPrice(priceInUSD, fromCurrency = 'USD', toCurrency = null) {
            const targetCurrency = toCurrency || this.currentCurrency;

            if (!this.exchangeRates[targetCurrency]) {
                return priceInUSD;
            }

            // Convert from source currency to USD first
            let priceInUSDBase = priceInUSD;
            if (fromCurrency !== 'USD' && this.exchangeRates[fromCurrency]) {
                priceInUSDBase = priceInUSD / this.exchangeRates[fromCurrency];
            }

            // Then convert to target currency
            const convertedPrice = priceInUSDBase * this.exchangeRates[targetCurrency];
            return convertedPrice;
        },

        formatPrice(price, currency = null) {
            const targetCurrency = currency || this.currentCurrency;
            const convertedPrice = this.convertPrice(price, 'USD', targetCurrency);

            const symbols = {
                USD: '$',
                EUR: '€',
                GBP: '£',
                AED: 'AED ',
                SAR: 'SAR ',
                EGP: 'EGP ',
                JPY: '¥',
                CAD: 'C$',
                AUD: 'A$'
            };

            const symbol = symbols[targetCurrency] || targetCurrency + ' ';

            // Format with 2 decimal places, except for JPY (no decimals)
            const decimals = targetCurrency === 'JPY' ? 0 : 2;
            const formattedPrice = convertedPrice.toFixed(decimals);

            return symbol + formattedPrice;
        },

        // Cart
        get cartCount() {
            return this.cart.reduce((total, item) => total + item.quantity, 0);
        },

        get cartTotal() {
            return this.cart.reduce((total, item) => {
                return total + (item.price * item.quantity);
            }, 0);
        },

        addToCart(product, quantity = 1) {
            const existingItem = this.cart.find(item => item.id === product.id);

            if (existingItem) {
                existingItem.quantity += quantity;
            } else {
                this.cart.push({
                    id: product.id,
                    name: product.name,
                    price: product.price,
                    image_url: product.image_url,
                    quantity: quantity
                });
            }

            this.saveCart();
            this.showNotification(this.t('cart.item_added') || 'Added to cart!', 'success');
        },

        removeFromCart(productId) {
            this.cart = this.cart.filter(item => item.id !== productId);
            this.saveCart();
        },

        updateCartQuantity(productId, quantity) {
            const item = this.cart.find(item => item.id === productId);
            if (item) {
                item.quantity = Math.max(1, quantity);
                this.saveCart();
            }
        },

        clearCart() {
            this.cart = [];
            this.saveCart();
        },

        saveCart() {
            localStorage.setItem('cart', JSON.stringify(this.cart));
        },

        // Notifications
        showNotification(message, type = 'info') {
            // Simple alert for now - you can replace with a better notification system
            if (type === 'error') {
                alert('Error: ' + message);
            } else {
                // Create a simple toast notification
                const toast = document.createElement('div');
                toast.className = `fixed bottom-4 right-4 px-6 py-3 rounded-lg shadow-lg z-50 ${
                    type === 'success' ? 'bg-green-500' : 'bg-blue-500'
                } text-white`;
                toast.textContent = message;
                document.body.appendChild(toast);

                setTimeout(() => {
                    toast.remove();
                }, 3000);
            }
        }
    };
}

// Helper function to get URL parameters
function getUrlParameter(name) {
    const urlParams = new URLSearchParams(window.location.search);
    return urlParams.get(name);
}

// Format date helper
function formatDate(dateString) {
    const date = new Date(dateString);
    return date.toLocaleDateString() + ' ' + date.toLocaleTimeString();
}
