import 'package:flutter_test/flutter_test.dart';
import 'package:templates/features/templates/dating_app/models/dating_conversation.dart';
import 'package:templates/features/templates/dating_app/models/dating_profile.dart';
import 'package:templates/features/templates/design_course/models/category.dart';
import 'package:templates/features/templates/finance_app/models/finance_transaction.dart';
import 'package:templates/features/templates/finance_app/models/spending_category.dart';
import 'package:templates/features/templates/hotel_booking/model/hotel_list_data.dart';

import '../localized_test_app.dart' show english;

void main() {
  test('course lesson labels pass each course count to the plural message', () {
    const singleLesson = Category(
      id: 'single-lesson',
      title: 'Single Lesson',
      imagePath: '',
      lessonCount: 1,
      money: 0,
      rating: 0,
    );

    final firstCourse = Category.categoryList(english).first;
    expect(singleLesson.lessonLabel(english), english.lessonCount(1));
    expect(firstCourse.lessonLabel(english), english.lessonCount(firstCourse.lessonCount));
  });

  test('hotel samples use stable unique identities', () {
    final hotels = HotelListData.samples(english);
    final ids = hotels.map((HotelListData hotel) => hotel.id).toSet();

    expect(ids, hasLength(hotels.length));
    expect(ids, everyElement(isNotEmpty));
    expect(hotels, everyElement(predicate<HotelListData>((HotelListData hotel) => hotel.id != hotel.imagePath)));
  });

  test('finance sample models expose stable values and bounded progress', () {
    expect(
      FinanceTransaction.samples(english).map((FinanceTransaction transaction) => transaction.id).toSet(),
      hasLength(5),
    );
    expect(FinanceTransaction.samples(english).first.isIncome, isTrue);
    expect(FinanceTransaction.samples(english).last.isIncome, isFalse);

    const overBudget = SpendingCategory(label: 'Sample', spent: 120, budget: 100, kind: SpendingCategoryKind.food);
    const noBudget = SpendingCategory(label: 'Sample', spent: 0, budget: 0, kind: SpendingCategoryKind.home);
    expect(overBudget.progress, 1);
    expect(noBudget.progress, 0);
  });

  test('dating profiles have stable identities and complete prompts', () {
    expect(DatingProfile.samples(english), hasLength(4));
    expect(
      DatingProfile.samples(english).map((DatingProfile profile) => profile.id).toSet(),
      hasLength(DatingProfile.samples(english).length),
    );
    expect(
      DatingProfile.samples(english).every(
        (DatingProfile profile) =>
            profile.name.isNotEmpty && profile.answer.isNotEmpty && profile.interests.length >= 3,
      ),
      isTrue,
    );
    expect(DatingConversation.samples(english), hasLength(4));
    expect(DatingConversation.samples(english).every((conversation) => conversation.messages.isNotEmpty), isTrue);
    expect(DatingConversation.samples(english).map((conversation) => conversation.id).toSet(), hasLength(4));
    expect(DatingConversation.samples(english).first.copyWith().unreadCount, 2);
    expect(DatingConversation.samples(english).first.copyWith(unreadCount: 0).unreadCount, 0);
  });
}
