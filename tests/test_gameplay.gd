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
	assert(_hand(evaluator, [2, 3, 4, 5]) == HandEvaluator.HandType.HIGH_CARD,
		"4 kartu bukan Straight")
	assert(_hand(evaluator, [2, 5, 9, 11, 13], Card.Suit.CLUBS) == HandEvaluator.HandType.FLUSH,
		"5 kartu satu suit harus Flush")
	assert(_hand(evaluator, [2, 2, 5, 5, 9]) == HandEvaluator.HandType.TWO_PAIR,
		"dua pasang harus Two Pair")
	assert(_hand(evaluator, [7, 7, 7, 2, 3]) == HandEvaluator.HandType.THREE_OF_A_KIND,
		"tiga kartu sama harus Three of a Kind")
	assert(_hand(evaluator, [8, 8, 8, 4, 4]) == HandEvaluator.HandType.FULL_HOUSE,
		"3+2 harus Full House")
	assert(_hand(evaluator, [6, 6, 6, 6, 2]) == HandEvaluator.HandType.FOUR_OF_A_KIND,
		"empat kartu sama harus Four of a Kind")

	# Skor hanya menghitung kartu yang relevan.
	var high := _evaluate(evaluator, [2, 3, 4, 6, 7])
	assert(high["score"] == 12, "High Card 7 = (5+7)*1 = 12, dapat " + str(high["score"]))
	var pair := _evaluate(evaluator, [9, 9, 3, 4, 5])
	assert(pair["score"] == 56, "Pair 9 = (10+18)*2 = 56, dapat " + str(pair["score"]))
	var two_pair := _evaluate(evaluator, [13, 13, 2, 2, 5])
	assert(two_pair["score"] == 88, "Two Pair K+2 = (20+24)*2 = 88, dapat " + str(two_pair["score"]))
	var trips := _evaluate(evaluator, [7, 7, 7, 2, 3])
	assert(trips["score"] == 153, "Trips 7 = (30+21)*3 = 153, dapat " + str(trips["score"]))
	var full_house := _evaluate(evaluator, [8, 8, 8, 4, 4])
	assert(full_house["score"] == 288, "Full House = (40+32)*4 = 288, dapat " + str(full_house["score"]))
	var quads := _evaluate(evaluator, [6, 6, 6, 6, 2])
	assert(quads["score"] == 588, "Quads 6 = (60+24)*7 = 588, dapat " + str(quads["score"]))
	var straight := _evaluate(evaluator, [5, 6, 7, 8, 9])
	assert(straight["score"] == 260, "Straight 5-9 = (30+35)*4 = 260, dapat " + str(straight["score"]))
	var flush := _evaluate(evaluator, [2, 5, 9, 11, 13], Card.Suit.CLUBS)
	assert(flush["score"] == 284, "Flush = (35+36)*4 = 284, dapat " + str(flush["score"]))
	var wheel := _evaluate(evaluator, [2, 3, 4, 5, Card.Rank.ACE], Card.Suit.SPADES)
	assert(wheel["score"] == 1000, "Wheel SF = (100+25)*8 = 1000, dapat " + str(wheel["score"]))
	var royal := _evaluate(evaluator, [10, 11, 12, 13, Card.Rank.ACE], Card.Suit.HEARTS)
	assert(royal["score"] == 1208, "Royal Flush = (100+51)*8 = 1208, dapat " + str(royal["score"]))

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

	# JPManager: biaya discard, aktivasi Joker, dan batas resource.
	var jp := JPManager.new()
	jp.reset_for_duel(0)
	assert(jp.jp_max == 10 and jp.jp_current == 10, "JP tanpa Joker harus 10")
	jp.reset_for_duel(2)
	assert(jp.jp_max == 18 and jp.jp_current == 18, "JP 2 Joker harus 18")
	assert(jp.spend_discard(3) and jp.jp_current == 15, "Discard 3 kartu = 3 JP")
	assert(not jp.spend_discard(16), "Discard tidak boleh melebihi JP")
	assert(jp.jp_current == 15, "JP gagal spend tidak boleh berubah")
	assert(jp.spend_joker(5) and jp.jp_current == 10, "Aktivasi Joker mengurangi JP")
	assert(not jp.spend_joker(11), "Joker tidak boleh dipakai jika JP kurang")
	jp.jp_current = 0
	assert(jp.is_empty(), "jp_current 0 harus dianggap kosong")
	jp.free()

	# JokerFactory: semua tipe bisa dibuat dan deskripsi tersembunyi sebelum reveal.
	for type in JokerData.JokerType.values():
		var joker := JokerFactory.create_by_type(type)
		assert(joker != null, "Joker type " + str(type) + " harus bisa dibuat")
		assert(joker.joker_type == type, "Joker type harus sesuai")
		assert(joker.display_name != "", "Joker harus punya nama")
		assert(joker.get_description() == "???", "Deskripsi Joker harus tersembunyi sebelum reveal")
		joker.reveal()
		assert(joker.get_description() == joker.description, "Deskripsi terbuka setelah reveal")
		if type == JokerData.JokerType.NONE:
			assert(joker.description == "???", "NONE tetap ??? meski sudah reveal")

	print("OK: HandEvaluator + DeckManager + JPManager + JokerFactory")
	quit()

func _hand(evaluator: HandEvaluator, ranks: Array, flush_suit = null) -> HandEvaluator.HandType:
	return _evaluate(evaluator, ranks, flush_suit)["hand_type"]

func _evaluate(evaluator: HandEvaluator, ranks: Array, flush_suit = null) -> Dictionary:
	var cards: Array[Card] = []
	var suits := [Card.Suit.HEARTS, Card.Suit.DIAMONDS, Card.Suit.CLUBS, Card.Suit.SPADES]
	for i in ranks.size():
		var card := Card.new()
		card.rank = ranks[i]
		card.suit = flush_suit if flush_suit != null else suits[i % suits.size()]
		cards.append(card)
	return evaluator.evaluate(cards)
