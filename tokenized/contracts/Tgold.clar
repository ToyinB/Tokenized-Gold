;; Tokenized Gold Contract
;; Represents physical gold backed by digital tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-contract-paused (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-recipient (err u107))
(define-constant err-invalid-input (err u108))
(define-constant max-uint u340282366920938463463374607431768211455)

;; Data Variables
(define-data-var token-name (string-ascii 32) "Tokenized Gold")
(define-data-var token-symbol (string-ascii 10) "TGOLD")
(define-data-var token-decimals uint u8)
(define-data-var total-supply uint u0)
(define-data-var contract-paused bool false)
(define-data-var mint-enabled bool true)
(define-data-var burn-enabled bool true)

;; Data Maps
(define-map token-balances principal uint)
(define-map token-allowances {owner: principal, spender: principal} uint)
(define-map authorized-operators principal bool)
(define-map gold-reserves 
  uint 
  {
    weight: uint,
    purity: uint,
    location: (string-ascii 100),
    custodian: principal,
    certificate-hash: (buff 32)
  }
)
(define-map reserve-counter uint uint)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-operator)
  (or (is-contract-owner)
      (default-to false (map-get? authorized-operators tx-sender))
  )
)

(define-private (check-contract-active)
  (if (var-get contract-paused)
    err-contract-paused
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-name)
  (ok (var-get token-name))
)

(define-read-only (get-symbol) 
  (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-balance (who principal))
  (ok (default-to u0 (map-get? token-balances who)))
)

(define-read-only (get-allowance (owner principal) (spender principal))
  (ok (default-to u0 (map-get? token-allowances {owner: owner, spender: spender})))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-gold-reserve (reserve-id uint))
  (ok (map-get? gold-reserves reserve-id))
)

(define-read-only (get-reserve-count)
  (ok (default-to u0 (map-get? reserve-counter u0)))
)

;; Internal Transfer Function
(define-private (transfer-internal (sender principal) (recipient principal) (amount uint))
  (let (
    (sender-balance (default-to u0 (map-get? token-balances sender)))
  )
    (if (>= sender-balance amount)
      (begin
        (map-set token-balances sender (- sender-balance amount))
        (map-set token-balances recipient 
          (+ (default-to u0 (map-get? token-balances recipient)) amount))
        (ok true)
      )
      err-insufficient-balance
    )
  )
)

;; Public Functions
(define-public (transfer (amount uint) (to principal) (memo (optional (buff 34))))
  (begin
    (try! (check-contract-active))
    (asserts! (and (> amount u0) (<= amount max-uint)) err-invalid-amount)
    (asserts! (and (not (is-eq to (as-contract tx-sender))) 
                   (not (is-eq to 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (try! (transfer-internal tx-sender to amount))
    (print {action: "transfer", sender: tx-sender, recipient: to, amount: amount, memo: memo})
    (ok true)
  )
)

(define-public (transfer-from (sender principal) (recipient principal) (amount uint))
  (let (
    (allowance (default-to u0 (map-get? token-allowances {owner: sender, spender: tx-sender})))
  )
    (try! (check-contract-active))
    (asserts! (and (> amount u0) (<= amount max-uint)) err-invalid-amount)
    (asserts! (and (not (is-eq sender (as-contract tx-sender))) 
                   (not (is-eq sender 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (asserts! (and (not (is-eq recipient (as-contract tx-sender))) 
                   (not (is-eq recipient 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (asserts! (>= allowance amount) err-insufficient-balance)
    (try! (transfer-internal sender recipient amount))
    (map-set token-allowances {owner: sender, spender: tx-sender} (- allowance amount))
    (print {action: "transfer-from", sender: sender, recipient: recipient, amount: amount, spender: tx-sender})
    (ok true)
  )
)

(define-public (approve (spender principal) (amount uint))
  (begin
    (try! (check-contract-active))
    (asserts! (and (> amount u0) (<= amount max-uint)) err-invalid-amount)
    (asserts! (and (not (is-eq spender (as-contract tx-sender))) 
                   (not (is-eq spender 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (map-set token-allowances {owner: tx-sender, spender: spender} amount)
    (print {action: "approve", owner: tx-sender, spender: spender, amount: amount})
    (ok true)
  )
)

(define-public (mint (recipient principal) (amount uint) (reserve-id uint))
  (begin
    (asserts! (is-authorized-operator) err-unauthorized)
    (asserts! (var-get mint-enabled) err-contract-paused)
    (asserts! (and (> amount u0) (<= amount max-uint)) err-invalid-amount)
    (asserts! (and (not (is-eq recipient (as-contract tx-sender))) 
                   (not (is-eq recipient 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (asserts! (is-some (map-get? gold-reserves reserve-id)) err-token-not-found)
    
    (var-set total-supply (+ (var-get total-supply) amount))
    (map-set token-balances recipient 
      (+ (default-to u0 (map-get? token-balances recipient)) amount))
    (print {action: "mint", recipient: recipient, amount: amount, reserve-id: reserve-id})
    (ok true)
  )
)

(define-public (burn (amount uint))
  (let (
    (balance (default-to u0 (map-get? token-balances tx-sender)))
  )
    (asserts! (var-get burn-enabled) err-contract-paused)
    (asserts! (and (> amount u0) (<= amount max-uint)) err-invalid-amount)
    (asserts! (>= balance amount) err-insufficient-balance)
    
    (var-set total-supply (- (var-get total-supply) amount))
    (map-set token-balances tx-sender (- balance amount))
    (print {action: "burn", user: tx-sender, amount: amount})
    (ok true)
  )
)

(define-public (add-gold-reserve 
  (weight uint) 
  (purity uint) 
  (location (string-ascii 100))
  (custodian principal)
  (certificate-hash (buff 32))
)
  (let (
    (reserve-id (+ (default-to u0 (map-get? reserve-counter u0)) u1))
  )
    (asserts! (is-authorized-operator) err-unauthorized)
    (asserts! (and (> weight u0) (<= weight max-uint)) err-invalid-amount)
    (asserts! (<= purity u1000) err-invalid-amount)
    (asserts! (> (len location) u0) err-invalid-input)
    (asserts! (and (not (is-eq custodian (as-contract tx-sender))) 
                   (not (is-eq custodian 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (asserts! (is-eq (len certificate-hash) u32) err-invalid-input)
    
    (map-set gold-reserves reserve-id {
      weight: weight,
      purity: purity,
      location: location,
      custodian: custodian,
      certificate-hash: certificate-hash
    })
    (map-set reserve-counter u0 reserve-id)
    (print {action: "add-reserve", reserve-id: reserve-id, weight: weight, purity: purity})
    (ok reserve-id)
  )
)

;; Administrative Functions
(define-public (set-contract-pause (paused bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (print {action: "pause-change", paused: paused})
    (ok true)
  )
)

(define-public (set-mint-enabled (enabled bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set mint-enabled enabled)
    (ok true)
  )
)

(define-public (set-burn-enabled (enabled bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set burn-enabled enabled)
    (ok true)
  )
)

(define-public (add-authorized-operator (operator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (and (not (is-eq operator (as-contract tx-sender))) 
                   (not (is-eq operator 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (map-set authorized-operators operator true)
    (print {action: "operator-added", operator: operator})
    (ok true)
  )
)

(define-public (remove-authorized-operator (operator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (and (not (is-eq operator (as-contract tx-sender))) 
                   (not (is-eq operator 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (map-delete authorized-operators operator)
    (print {action: "operator-removed", operator: operator})
    (ok true)
  )
)

;; Emergency Functions
(define-public (emergency-transfer (from principal) (to principal) (amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (var-get contract-paused) err-contract-paused)
    (asserts! (and (> amount u0) (<= amount max-uint)) err-invalid-amount)
    (asserts! (and (not (is-eq from (as-contract tx-sender))) 
                   (not (is-eq from 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (asserts! (and (not (is-eq to (as-contract tx-sender))) 
                   (not (is-eq to 'SP000000000000000000002Q6VF78))) err-invalid-recipient)
    (try! (transfer-internal from to amount))
    (print {action: "emergency-transfer", from: from, to: to, amount: amount})
    (ok true)
  )
)