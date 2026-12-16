extends SceneTree

## Jalankan: godot --headless --path . --script res://tests/test_gameplay.gd

func _init() -> void:
	var evaluator := HandEvaluator.new()

	assert(_hand(evaluator, [2, 3, 4, 5, Card.Rank.ACE]) == HandEvaluator.HandType.STRAIGHT,
		"A-2-3-4-5 harus Straight")
	assert(_hand(evaluator, [2, 3, 4, 5, Card.Rank.ACE], Card.Suit.SPADES)
		== HandEvaluator.HandType.STRAIGHT_FLUSH, "Wheel flush harus Straight Flush")
	assert(_hand(evaluator, [10, 11, 12, 13, Card.Rank.ACE], Card.Suit.HEARTS)
		== HandEvaluator.HandType.ROYAL_FLUSH, "10-J-Q-K-A harus Royal Flush")
	assert(_hand(evaluator, [2, 3, 4, 6, 7]) == HandEvaluator.HandType.HIGH_CARD,
		"2-3-4-6-7 bukan Straight")
	assert(_hand(evaluator, [9, 9, 3, 4, 5]) == HandEvaluator.HandType.PAIR,
		"9-9 harus Pair")

	# Deck tidak boleh kehilangan kartu saat hand di-deal ulang.
	var deck := DeckManager.new()
	deck.build_deck()
	deck.shuffle_deck()
	deck.deal_hand()
	deck.deal_hand()
	var total := deck.draw_pile.size() + deck.hand.size() + deck.discard_pile.size()
	assert(deck.hand.size() == DeckManager.HAND_SIZE, "Hand harus 7 kartu")
	assert(total == 52, "Total kartu harus tetap 52, dapat " + str(total))
	deck.free()

	print("OK: HandEvaluator + DeckManager")
	quit()

func _hand(evaluator: HandEvaluator, ranks: Array, flush_suit = null) -> HandEvaluator.HandType:
	var cards: Array[Card] = []
	var suits := [Card.Suit.HEARTS, Card.Suit.DIAMONDS, Card.Suit.CLUBS, Card.Suit.SPADES]
	for i in ranks.size():
		var card := Card.new()
		card.rank = ranks[i]
		card.suit = flush_suit if flush_suit != null else suits[i % suits.size()]
		cards.append(card)
	return evaluator.evaluate(cards)["hand_type"]
