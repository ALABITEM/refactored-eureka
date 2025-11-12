;; RecipeVault - Decentralized Secret Recipe Protection on Stacks
;; A smart contract for safeguarding culinary masterpieces with blockchain timestamps

;; Constants
(define-constant HEAD_CHEF tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u500))
(define-constant ERR_RECIPE_PROTECTED (err u501))
(define-constant ERR_RECIPE_NOT_EXISTS (err u502))
(define-constant ERR_INVALID_HASH (err u503))
(define-constant ERR_COST_ERROR (err u504))
(define-constant ERR_TRANSFER_ERROR (err u505))
(define-constant ERR_INVALID_DISH_NAME (err u506))
(define-constant ERR_INSUFFICIENT_BALANCE (err u507))

;; Data Variables
(define-data-var protection-cost uint u2500000) ;; 2.5 STX in microSTX
(define-data-var recipes-protected uint u0)
(define-data-var kitchen-active bool true)

;; Data Maps
(define-map recipe-vault
  { recipe-hash: (buff 32) }
  {
    chef: principal,
    protected-time: uint,
    blockchain-block: uint,
    dish-name: (string-ascii 256),
    protection-fee: uint
  }
)

(define-map chef-portfolio
  { chef: principal }
  { recipe-total: uint }
)

(define-map recipe-creator
  { recipe-hash: (buff 32) }
  { creator: principal }
)

;; Public Functions

;; Protect a secret recipe
(define-public (protect-recipe (recipe-hash (buff 32)) (dish-name (string-ascii 256)))
  (let
    (
      (security-fee (var-get protection-cost))
      (block-now block-height)
      (timestamp-now (unwrap! (get-block-info? time block-now) ERR_INVALID_HASH))
    )
    ;; Validate kitchen is active
    (asserts! (var-get kitchen-active) ERR_NOT_AUTHORIZED)
    
    ;; Validate recipe-hash
    (asserts! (> (len recipe-hash) u0) ERR_INVALID_HASH)
    (asserts! (is-eq (len recipe-hash) u32) ERR_INVALID_HASH)
    
    ;; Validate dish-name
    (asserts! (> (len dish-name) u0) ERR_INVALID_DISH_NAME)
    (asserts! (<= (len dish-name) u256) ERR_INVALID_DISH_NAME)
    
    ;; Validate recipe is not already protected
    (asserts! (is-none (map-get? recipe-vault { recipe-hash: recipe-hash })) ERR_RECIPE_PROTECTED)
    
    ;; Process protection payment
    (try! (stx-transfer? security-fee tx-sender (as-contract tx-sender)))
    
    ;; Secure recipe in vault
    (map-set recipe-vault
      { recipe-hash: recipe-hash }
      {
        chef: tx-sender,
        protected-time: timestamp-now,
        blockchain-block: block-now,
        dish-name: dish-name,
        protection-fee: security-fee
      }
    )
    
    ;; Establish creator rights
    (map-set recipe-creator
      { recipe-hash: recipe-hash }
      { creator: tx-sender }
    )
    
    ;; Update chef's portfolio
    (map-set chef-portfolio
      { chef: tx-sender }
      { recipe-total: (+ (get-chef-recipes tx-sender) u1) }
    )
    
    ;; Increment global registry
    (var-set recipes-protected (+ (var-get recipes-protected) u1))
    
    (ok { 
      recipe-hash: recipe-hash,
      chef: tx-sender,
      protected-time: timestamp-now,
      blockchain-block: block-now
    })
  )
)

;; Verify recipe protection
(define-public (verify-recipe (recipe-hash (buff 32)))
  (match (map-get? recipe-vault { recipe-hash: recipe-hash })
    recipe-data (ok recipe-data)
    ERR_RECIPE_NOT_EXISTS
  )
)

;; Update dish name
(define-public (update-dish-name (recipe-hash (buff 32)) (new-name (string-ascii 256)))
  (let
    (
      (recipe-data (unwrap! (map-get? recipe-vault { recipe-hash: recipe-hash }) ERR_RECIPE_NOT_EXISTS))
      (creator-info (unwrap! (map-get? recipe-creator { recipe-hash: recipe-hash }) ERR_RECIPE_NOT_EXISTS))
    )
    ;; Validate caller is the creator
    (asserts! (is-eq tx-sender (get creator creator-info)) ERR_NOT_AUTHORIZED)
    
    ;; Validate recipe-hash
    (asserts! (> (len recipe-hash) u0) ERR_INVALID_HASH)
    (asserts! (is-eq (len recipe-hash) u32) ERR_INVALID_HASH)
    
    ;; Validate new-name
    (asserts! (> (len new-name) u0) ERR_INVALID_DISH_NAME)
    (asserts! (<= (len new-name) u256) ERR_INVALID_DISH_NAME)
    
    (map-set recipe-vault
      { recipe-hash: recipe-hash }
      (merge recipe-data { dish-name: new-name })
    )
    
    (ok true)
  )
)

;; Batch protect multiple recipes
(define-public (protect-cookbook (hash-list (list 10 (buff 32))) (name-list (list 10 (string-ascii 256))))
  (let
    (
      (bulk-fee (* (var-get protection-cost) (len hash-list)))
    )
    (asserts! (var-get kitchen-active) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (len hash-list) (len name-list)) ERR_INVALID_HASH)
    (asserts! (> (len hash-list) u0) ERR_INVALID_HASH)
    
    ;; Collect bulk payment
    (try! (stx-transfer? bulk-fee tx-sender (as-contract tx-sender)))
    
    ;; Protect cookbook
    (ok (map secure-single-recipe hash-list name-list))
  )
)

;; Admin Functions

;; Modify protection cost (head chef only)
(define-public (modify-protection-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender HEAD_CHEF) ERR_NOT_AUTHORIZED)
    (asserts! (> new-cost u0) ERR_COST_ERROR)
    (var-set protection-cost new-cost)
    (ok new-cost)
  )
)

;; Toggle kitchen operations
(define-public (toggle-kitchen (active bool))
  (begin
    (asserts! (is-eq tx-sender HEAD_CHEF) ERR_NOT_AUTHORIZED)
    (var-set kitchen-active active)
    (ok active)
  )
)

;; Withdraw collected fees (head chef only)
(define-public (withdraw-fees (amount uint) (receiver principal))
  (let
    (
      (contract-balance (stx-get-balance (as-contract tx-sender)))
    )
    ;; Only head chef can withdraw
    (asserts! (is-eq tx-sender HEAD_CHEF) ERR_NOT_AUTHORIZED)
    
    ;; Validate amount is positive
    (asserts! (> amount u0) ERR_COST_ERROR)
    
    ;; Validate contract has sufficient balance
    (asserts! (>= contract-balance amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Validate receiver is not the sender
    (asserts! (not (is-eq receiver tx-sender)) ERR_NOT_AUTHORIZED)
    
    ;; Transfer fees
    (try! (as-contract (stx-transfer? amount tx-sender receiver)))
    
    (ok amount)
  )
)

;; Read-only Functions

;; Fetch recipe information
(define-read-only (fetch-recipe-info (recipe-hash (buff 32)))
  (map-get? recipe-vault { recipe-hash: recipe-hash })
)

;; Get recipe creator
(define-read-only (get-recipe-creator (recipe-hash (buff 32)))
  (map-get? recipe-creator { recipe-hash: recipe-hash })
)

;; Check if recipe is protected
(define-read-only (is-recipe-protected (recipe-hash (buff 32)))
  (is-some (map-get? recipe-vault { recipe-hash: recipe-hash }))
)

;; Get chef's recipe count
(define-read-only (get-chef-recipes (chef principal))
  (default-to u0 (get recipe-total (map-get? chef-portfolio { chef: chef })))
)

;; Get current protection cost
(define-read-only (get-protection-cost)
  (var-get protection-cost)
)

;; Get total protected recipes
(define-read-only (get-total-protected)
  (var-get recipes-protected)
)

;; Check kitchen status
(define-read-only (is-kitchen-active)
  (var-get kitchen-active)
)

;; Get kitchen overview
(define-read-only (get-kitchen-overview)
  {
    head-chef: HEAD_CHEF,
    recipes-secured: (var-get recipes-protected),
    current-cost: (var-get protection-cost),
    active: (var-get kitchen-active)
  }
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Private Functions

;; Helper for batch protection
(define-private (secure-single-recipe (recipe-hash (buff 32)) (dish-name (string-ascii 256)))
  (let
    (
      (block-now block-height)
      (timestamp-now (unwrap-panic (get-block-info? time block-now)))
    )
    ;; Validate before securing
    (if (and 
          (> (len recipe-hash) u0)
          (is-eq (len recipe-hash) u32)
          (> (len dish-name) u0)
          (<= (len dish-name) u256)
          (is-none (map-get? recipe-vault { recipe-hash: recipe-hash })))
      (begin
        (map-set recipe-vault
          { recipe-hash: recipe-hash }
          {
            chef: tx-sender,
            protected-time: timestamp-now,
            blockchain-block: block-now,
            dish-name: dish-name,
            protection-fee: (var-get protection-cost)
          }
        )
        (map-set recipe-creator
          { recipe-hash: recipe-hash }
          { creator: tx-sender }
        )
        (map-set chef-portfolio
          { chef: tx-sender }
          { recipe-total: (+ (get-chef-recipes tx-sender) u1) }
        )
        (var-set recipes-protected (+ (var-get recipes-protected) u1))
        { secured: true, hash: recipe-hash }
      )
      { secured: false, hash: recipe-hash }
    )
  )
)

;; Validation Functions

;; Validate hash format
(define-read-only (is-valid-hash (recipe-hash (buff 32)))
  (and 
    (> (len recipe-hash) u0)
    (is-eq (len recipe-hash) u32)
  )
)

;; Validate dish name format
(define-read-only (is-valid-dish-name (dish-name (string-ascii 256)))
  (and
    (> (len dish-name) u0)
    (<= (len dish-name) u256)
  )
)

;; Get chef statistics
(define-read-only (get-chef-stats (chef principal))
  {
    recipes-count: (get-chef-recipes chef),
    total-investment: (* (get-chef-recipes chef) (var-get protection-cost))
  }
)