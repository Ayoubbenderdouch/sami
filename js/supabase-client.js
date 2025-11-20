// Initialize Supabase Client
const { createClient } = supabase;
const supabaseClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

// Database Helper Functions
const db = {
    // Products
    async getProducts(filters = {}) {
        let query = supabaseClient
            .from('products')
            .select('*')
            .eq('is_active', true);

        if (filters.category_id) {
            query = query.eq('category_id', filters.category_id);
        }

        if (filters.search) {
            query = query.ilike('name', `%${filters.search}%`);
        }

        if (filters.limit) {
            query = query.limit(filters.limit);
        }

        const { data, error } = await query;
        if (error) {
            console.error('Error fetching products:', error);
            return [];
        }
        return data || [];
    },

    async getProduct(id) {
        const { data, error } = await supabaseClient
            .from('products')
            .select('*')
            .eq('id', id)
            .single();

        if (error) {
            console.error('Error fetching product:', error);
            return null;
        }
        return data;
    },

    // Categories
    async getCategories() {
        const { data, error } = await supabaseClient
            .from('categories')
            .select('*')
            .eq('is_active', true)
            .order('name');

        if (error) {
            console.error('Error fetching categories:', error);
            return [];
        }
        return data || [];
    },

    // Orders
    async createOrder(orderData) {
        const { data, error } = await supabaseClient
            .from('orders')
            .insert([orderData])
            .select()
            .single();

        if (error) {
            console.error('Error creating order:', error);
            throw error;
        }
        return data;
    },

    async createOrderItems(items) {
        const { data, error } = await supabaseClient
            .from('order_items')
            .insert(items)
            .select();

        if (error) {
            console.error('Error creating order items:', error);
            throw error;
        }
        return data;
    },

    async getOrders(userId) {
        const { data, error } = await supabaseClient
            .from('orders')
            .select(`
                *,
                order_items (
                    *,
                    products (*)
                )
            `)
            .eq('user_id', userId)
            .order('created_at', { ascending: false });

        if (error) {
            console.error('Error fetching orders:', error);
            return [];
        }
        return data || [];
    },

    async getOrder(orderId) {
        const { data, error } = await supabaseClient
            .from('orders')
            .select(`
                *,
                order_items (
                    *,
                    products (*)
                )
            `)
            .eq('id', orderId)
            .single();

        if (error) {
            console.error('Error fetching order:', error);
            return null;
        }
        return data;
    },

    // User Profile
    async updateUserProfile(userId, profileData) {
        const { data, error } = await supabaseClient
            .from('profiles')
            .update(profileData)
            .eq('id', userId)
            .select()
            .single();

        if (error) {
            console.error('Error updating profile:', error);
            throw error;
        }
        return data;
    },

    async getUserProfile(userId) {
        const { data, error } = await supabaseClient
            .from('profiles')
            .select('*')
            .eq('id', userId)
            .single();

        if (error) {
            console.error('Error fetching profile:', error);
            return null;
        }
        return data;
    }
};

// Auth Helper Functions
const auth = {
    async signUp(email, password, userData = {}) {
        const { data, error } = await supabaseClient.auth.signUp({
            email,
            password,
            options: {
                data: userData
            }
        });

        if (error) {
            console.error('Error signing up:', error);
            throw error;
        }
        return data;
    },

    async signIn(email, password) {
        const { data, error } = await supabaseClient.auth.signInWithPassword({
            email,
            password
        });

        if (error) {
            console.error('Error signing in:', error);
            throw error;
        }
        return data;
    },

    async signOut() {
        const { error } = await supabaseClient.auth.signOut();
        if (error) {
            console.error('Error signing out:', error);
            throw error;
        }
    },

    async getCurrentUser() {
        const { data: { user } } = await supabaseClient.auth.getUser();
        return user;
    },

    async getSession() {
        const { data: { session } } = await supabaseClient.auth.getSession();
        return session;
    },

    onAuthStateChange(callback) {
        return supabaseClient.auth.onAuthStateChange(callback);
    }
};

// Storage Helper Functions
const storage = {
    async uploadFile(bucket, path, file) {
        const { data, error } = await supabaseClient.storage
            .from(bucket)
            .upload(path, file);

        if (error) {
            console.error('Error uploading file:', error);
            throw error;
        }
        return data;
    },

    getPublicUrl(bucket, path) {
        const { data } = supabaseClient.storage
            .from(bucket)
            .getPublicUrl(path);

        return data.publicUrl;
    }
};
