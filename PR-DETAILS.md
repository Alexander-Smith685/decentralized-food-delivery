## Local Delivery Coordinator

### Overview
This PR introduces a community-based food delivery platform that eliminates high commission fees, empowers local restaurants and drivers, and promotes sustainable delivery options.

### Key Features

**User Management**
- Multi-role registration (restaurants, drivers, customers)
- Verification system for trust and safety
- Activity tracking across all user types
- Comprehensive rating system

**Restaurant Features**
- Restaurant profile setup with location and cuisine type
- Menu item management with availability controls
- Order acceptance and status updates
- Revenue tracking with transparent commission (2%)
- Featured restaurant promotion

**Driver Features**
- Flexible delivery method selection (bicycle, electric, car)
- Availability toggle for work-life balance
- Eco-friendly delivery bonuses (20% for bicycle, 10% for electric)
- Earnings and delivery count tracking
- Direct tip integration

**Order Management**
- Complete order lifecycle management (pending → accepted → preparing → ready → picked-up → delivered)
- Escrow-based payment protection
- Real-time status updates
- Tip addition during delivery
- Order cancellation with automatic refunds

**Sustainable Delivery**
- Carbon offset calculation per delivery
- Eco-friendly delivery incentives
- Method-based bonus structure
- Environmental impact tracking

**Rating System**
- Post-delivery rating for drivers and restaurants
- Average rating calculation
- Comment system for detailed feedback
- Rating-based quality assurance

### Contract Functions

**Public Functions - User Management:**
- `register-user` - Register as restaurant, driver, or customer
- `verify-user` - Admin verification
- `setup-restaurant` - Complete restaurant profile
- `setup-driver` - Configure driver profile and delivery method
- `set-driver-availability` - Toggle driver availability

**Public Functions - Menu:**
- `add-menu-item` - Add items to restaurant menu
- `update-item-availability` - Toggle menu item availability

**Public Functions - Orders:**
- `create-order` - Place order with escrow
- `accept-order` - Restaurant accepts order
- `update-order-status` - Update to preparing/ready
- `accept-delivery` - Driver accepts delivery
- `complete-delivery` - Finish delivery and release payments
- `add-tip` - Add tip during delivery
- `cancel-order` - Cancel with refund

**Public Functions - Ratings:**
- `rate-order` - Submit rating and comment

**Read-Only Functions:**
- `get-user` - User profile details
- `get-restaurant` - Restaurant information
- `get-driver` - Driver details
- `get-order` - Order information
- `get-order-payment` - Payment breakdown
- `get-menu-item` - Menu item details
- `get-rating` - Rating information
- `get-user-average-rating` - Calculate average rating

### Technical Details
- **Contract Length:** 567 lines
- **Data Maps:** 7 (users, restaurants, drivers, orders, order-payments, ratings, restaurant-menu-items)
- **Platform Fee:** 2% (significantly lower than traditional platforms)
- **Eco Bonuses:** 20% bicycle, 10% electric vehicle
- **Payment Model:** Escrow-based with automatic distribution

### Delivery Methods
- **Bicycle:** Zero emissions, 20% eco bonus
- **Electric:** Low emissions, 10% eco bonus
- **Car:** Standard delivery, carbon tracking

### Order Flow
1. Customer creates order with escrow
2. Restaurant accepts and prepares
3. Driver accepts when ready
4. Driver picks up order
5. Driver completes delivery
6. Payments automatically distributed
7. Parties rate each other

### Testing
Run `clarinet check` to verify contract syntax and functionality.

### Benefits
- **For Restaurants:** 2% commission vs 20-30% on traditional platforms
- **For Drivers:** Fair wages + eco bonuses + 100% tips
- **For Customers:** Support local businesses, transparent pricing
- **For Environment:** Incentivized sustainable delivery options