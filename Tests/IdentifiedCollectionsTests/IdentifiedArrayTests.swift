import OrderedCollections
import XCTest

@testable import IdentifiedCollections

#if $RetroactiveAttribute
  extension Int: @retroactive Identifiable { public var id: Self { self } }
#else
  extension Int: Identifiable { public var id: Self { self } }
#endif

private struct User: Equatable, Identifiable {
  let id: Int
  var name: String
}

final class IdentifiedArrayTests: XCTestCase {
  func testIds() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.ids, [1, 2, 3])
  }

  func testElements() {
    let array: IdentifiedArray = [
      User(id: 1, name: "Blob"),
      User(id: 2, name: "Blob, Jr."),
      User(id: 3, name: "Blob, Sr."),
    ]

    XCTAssertEqual(array.elements, array.map { $0 })
  }

  func testSubscriptId() {
    var array: IdentifiedArray = [
      User(id: 1, name: "Blob"),
      User(id: 2, name: "Blob, Jr."),
      User(id: 3, name: "Blob, Sr."),
    ]
    XCTAssertEqual(array[id: 1], User(id: 1, name: "Blob"))
    XCTAssertEqual(array[id: 2], User(id: 2, name: "Blob, Jr."))
    XCTAssertEqual(array[id: 3], User(id: 3, name: "Blob, Sr."))
    array[id: 1]?.name += ", Esq."
    XCTAssertEqual(array[id: 1], User(id: 1, name: "Blob, Esq."))
    array[id: 2]?.name.removeLast(5)
    XCTAssertEqual(array[id: 2], User(id: 2, name: "Blob"))
    array[id: 3]?.name.removeLast(5)
    XCTAssertEqual(array[id: 3], User(id: 3, name: "Blob"))
    array[id: 3] = nil
    XCTAssertEqual(array[id: 3], nil)

    array[id: 4] = User(id: 4, name: "Blob, Sr.")
    XCTAssertEqual(
      array,
      [
        User(id: 1, name: "Blob, Esq."),
        User(id: 2, name: "Blob"),
        User(id: 4, name: "Blob, Sr."),
      ]
    )
  }

  func testContainsElement() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertTrue(array.contains(2))
  }

  func testIndexId() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.index(id: 2), 1)
  }

  func testRemoveElement() {
    var array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.remove(2), 2)
    XCTAssertEqual(array, [1, 3])
  }

  func testRemoveId() {
    var array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.remove(id: 2), 2)
    XCTAssertEqual(array, [1, 3])
  }

  func testCodable() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(
      try JSONDecoder().decode(IdentifiedArray.self, from: JSONEncoder().encode(array)),
      array
    )
    XCTAssertEqual(
      try JSONDecoder().decode(IdentifiedArray.self, from: Data("[1,2,3]".utf8)),
      array
    )
    XCTAssertThrowsError(
      try JSONDecoder().decode(IdentifiedArrayOf<Int>.self, from: Data("[1,1,1]".utf8))
    ) { error in
      guard case DecodingError.dataCorrupted(let ctx) = error
      else { return XCTFail() }
      XCTAssertEqual(ctx.debugDescription, "Duplicate element at offset 1")
    }
  }

  func testCustomDebugStringConvertible() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.debugDescription, "IdentifiedArray<Int>([1, 2, 3])")
  }

  func testCustomReflectable() {
    let array: IdentifiedArray = [1, 2, 3]
    let mirror = Mirror(reflecting: array)
    XCTAssertEqual(mirror.displayStyle, .collection)
    XCTAssert(mirror.superclassMirror == nil)
    XCTAssertEqual(mirror.children.compactMap { $0.label }.isEmpty, true)
    XCTAssertEqual(mirror.children.map { $0.value as? Int }, array.map { $0 })
  }

  func testCustomStringConvertible() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.description, "[1, 2, 3]")
  }

  func testHashable() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(Set([array]), Set([array, array]))
  }

  func testInitUncheckedUniqueElements() {
    let array = IdentifiedArray(uncheckedUniqueElements: [1, 2, 3])
    XCTAssertEqual(array, [1, 2, 3])
  }

  func testInitUniqueElementsSelf() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(IdentifiedArray(uniqueElements: array), [1, 2, 3])
  }

  func testInitUniqueElementsSubSequence() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(IdentifiedArray(uniqueElements: array[...]), [1, 2, 3])
  }

  func testInitUniqueElements() {
    let array = IdentifiedArray(uniqueElements: [1, 2, 3])
    XCTAssertEqual(array, [1, 2, 3])
  }

  func testSelfInit() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(IdentifiedArray(array), [1, 2, 3])
  }

  func testSubsequenceInit() {
    let array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(IdentifiedArray(array[...]), [1, 2, 3])
  }

  func testInitIDUniquingElements() {
    struct Model: Equatable {
      let id: Int
      let data: String
    }
    // Choose first element
    do {
      let array = IdentifiedArray(
        [
          Model(id: 1, data: "A"),
          Model(id: 2, data: "B"),
          Model(id: 1, data: "AAAA"),
        ],
        id: \.id
      ) { lhs, _ in lhs }

      XCTAssertEqual(
        array,
        IdentifiedArray(
          uniqueElements: [
            Model(id: 1, data: "A"),
            Model(id: 2, data: "B"),
          ],
          id: \.id
        )
      )
    }
    // Choose later element
    do {
      let array = IdentifiedArray(
        [
          Model(id: 1, data: "A"),
          Model(id: 2, data: "B"),
          Model(id: 1, data: "AAAA"),
        ],
        id: \.id
      ) { _, rhs in rhs }

      XCTAssertEqual(
        array,
        IdentifiedArray(
          uniqueElements: [
            Model(id: 1, data: "AAAA"),
            Model(id: 2, data: "B"),
          ],
          id: \.id
        )
      )
    }
  }

  func testInitUniquingElements() {
    struct Model: Equatable, Identifiable {
      let id: Int
      let data: String
    }
    // Choose first element
    do {
      let array = IdentifiedArray(
        [
          Model(id: 1, data: "A"),
          Model(id: 2, data: "B"),
          Model(id: 1, data: "AAAA"),
        ]
      ) { lhs, _ in lhs }

      XCTAssertEqual(
        array,
        IdentifiedArray(
          uniqueElements: [
            Model(id: 1, data: "A"),
            Model(id: 2, data: "B"),
          ]
        )
      )
    }
    // Choose later element
    do {
      let array = IdentifiedArray(
        [
          Model(id: 1, data: "A"),
          Model(id: 2, data: "B"),
          Model(id: 1, data: "AAAA"),
        ]
      ) { _, rhs in rhs }

      XCTAssertEqual(
        array,
        IdentifiedArray(
          uniqueElements: [
            Model(id: 1, data: "AAAA"),
            Model(id: 2, data: "B"),
          ]
        )
      )
    }
  }

  func testAppend() {
    var array: IdentifiedArray = [1, 2, 3]
    var (inserted, index) = array.append(4)
    XCTAssertEqual(inserted, true)
    XCTAssertEqual(index, 3)
    XCTAssertEqual(array, [1, 2, 3, 4])
    (inserted, index) = array.append(2)
    XCTAssertEqual(inserted, false)
    XCTAssertEqual(index, 1)
    XCTAssertEqual(array, [1, 2, 3, 4])
  }

  func testAppendContentsOf() {
    var array: IdentifiedArray = [1, 2, 3]
    array.append(contentsOf: [1, 4, 3, 5])
    XCTAssertEqual(array, [1, 2, 3, 4, 5])
  }

  func testInsert() {
    var array: IdentifiedArray = [1, 2, 3]
    var (inserted, index) = array.insert(0, at: 0)
    XCTAssertEqual(inserted, true)
    XCTAssertEqual(index, 0)
    XCTAssertEqual(array, [0, 1, 2, 3])
    (inserted, index) = array.insert(2, at: 0)
    XCTAssertEqual(inserted, false)
    XCTAssertEqual(index, 2)
    XCTAssertEqual(array, [0, 1, 2, 3])
  }

  func testUpdateAt() {
    var array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.update(2, at: 1), 2)
  }

  func testUpdateOrAppend() {
    var array: IdentifiedArray = [1, 2, 3]
    XCTAssertEqual(array.updateOrAppend(4), nil)
    XCTAssertEqual(array, [1, 2, 3, 4])
    XCTAssertEqual(array.updateOrAppend(2), 2)
  }

  func testUpdateOrInsert() {
    var array: IdentifiedArray = [1, 2, 3]
    var (originalMember, index) = array.updateOrInsert(0, at: 0)
    XCTAssertEqual(originalMember, nil)
    XCTAssertEqual(index, 0)
    XCTAssertEqual(array, [0, 1, 2, 3])
    (originalMember, index) = array.updateOrInsert(2, at: 0)
    XCTAssertEqual(originalMember, 2)
    XCTAssertEqual(index, 2)
    XCTAssertEqual(array, [0, 1, 2, 3])
  }

  func testPartition() {
    var array: IdentifiedArray = [1, 2]

    let index = array.partition { $0.id == 1 }

    XCTAssertEqual(index, 1)
    XCTAssertEqual(array, [2, 1])

    for id in array.ids {
      XCTAssertEqual(id, array[id: id]?.id)
    }
  }

  func testMoveFromOffsetsToOffset() {
    var array: IdentifiedArray = [1, 2, 3]
    array.move(fromOffsets: [0, 2], toOffset: 0)
    XCTAssertEqual(array, [1, 3, 2])

    array = [1, 2, 3]
    array.move(fromOffsets: [0, 2], toOffset: 1)
    XCTAssertEqual(array, [1, 3, 2])

    array = [1, 2, 3]
    array.move(fromOffsets: [0, 2], toOffset: 2)
    XCTAssertEqual(array, [2, 1, 3])
  }

  func testRemoveAtOffsets() {
    var array: IdentifiedArray = [1, 2, 3]
    array.remove(atOffsets: [0, 2])
    XCTAssertEqual(array, [2])
  }
  func testEquatable() {
    struct Foo: Identifiable, Equatable {
      var id: String = "id"
      var value: String = "value"
    }
    // Create arrays using all of the initializers
    var arrays: [IdentifiedArray<String, Foo>] = [
      IdentifiedArray<String, Foo>(),
      IdentifiedArray<String, Foo>(uncheckedUniqueElements: [], id: \.id),
      IdentifiedArray<String, Foo>(uniqueElements: [], id: \.id),
      IdentifiedArray<String, Foo>(uncheckedUniqueElements: []),
      IdentifiedArray<String, Foo>(uniqueElements: []),
    ]
    arrays.forEach({ lhs in
      arrays.forEach({ rhs in
        XCTAssertEqual(lhs, rhs)
      })
    })
    // add an element to each array
    arrays.indices.forEach({
      arrays[$0].append(Foo())
    })
    arrays.forEach({ lhs in
      arrays.forEach({ rhs in
        XCTAssertEqual(lhs, rhs)
      })
    })
    // modify all arrays
    arrays.indices.forEach({
      arrays[$0].append(Foo(id: "id2", value: "\($0)"))
    })
    arrays.enumerated().forEach({ lhsIndex, lhs in
      arrays.enumerated().forEach({ rhsIndex, rhs in
        guard rhsIndex != lhsIndex else { return }
        XCTAssertNotEqual(lhs, rhs)
      })
    })
  }

  func testIdentifiedArraySubscript() {
    struct Item: Identifiable {
      let id: Int
    }
    var items: IdentifiedArrayOf<Item> = [Item(id: 1), Item(id: 2), Item(id: 3)]
    items[1] = Item(id: 4)
    XCTAssertEqual(3, items.count)
    XCTAssertEqual([1, 4, 3], items.map(\.id))
  }

  func testDiscontiguousSliceConcatenation() {
    let models = [
      User(id: 1, name: "Blob"),
      User(id: 2, name: "Blob, Jr."),
      User(id: 3, name: "Blob, Sr."),
    ]
    let identifiedModels = IdentifiedArrayOf(uniqueElements: models)

    // prefix + suffix
    do {
      let fromSlices: Slice<IdentifiedArrayOf<User>> =
        identifiedModels.prefix(1) + identifiedModels.suffix(1)
      let fromArrays = Array(identifiedModels.prefix(1)) + Array(identifiedModels.suffix(1))

      XCTAssertEqual(fromSlices.count, 2)
      XCTAssertEqual(Array(fromSlices), fromArrays)
      XCTAssertEqual(IdentifiedArray(fromSlices), IdentifiedArray(uniqueElements: fromArrays))
      XCTAssertEqual(fromSlices.base, IdentifiedArray(uniqueElements: fromArrays))
    }

    // suffix + prefix (reversed order)
    do {
      let fromSlices = identifiedModels.suffix(1) + identifiedModels.prefix(1)
      let fromArrays = Array(identifiedModels.suffix(1)) + Array(identifiedModels.prefix(1))

      XCTAssertEqual(fromSlices.count, 2)
      XCTAssertEqual(Array(fromSlices), fromArrays)
      XCTAssertEqual(IdentifiedArray(fromSlices), IdentifiedArray(uniqueElements: fromArrays))
    }

    // Chained slice concatenation
    do {
      let fromSlices =
        identifiedModels.prefix(1) + identifiedModels.suffix(1) + identifiedModels[1..<2]
      XCTAssertEqual(
        Array(fromSlices),
        [models[0], models[2], models[1]]
      )
    }

    // Overlapping slices / duplicate IDs
    do {
      let overlapping = identifiedModels.prefix(2) + identifiedModels.suffix(2)
      XCTAssertEqual(Array(overlapping), models)

      let samePrefix = identifiedModels.prefix(1) + identifiedModels.prefix(1)
      XCTAssertEqual(Array(samePrefix), [models[0]])

      let sameSuffix = identifiedModels.suffix(1) + identifiedModels.suffix(1)
      XCTAssertEqual(Array(sameSuffix), [models[2]])

      let duplicateWithDifferentValue =
        identifiedModels.prefix(2)
        + [User(id: 2, name: "Duplicate"), User(id: 4, name: "Blob, IV")]
      XCTAssertEqual(
        Array(duplicateWithDifferentValue),
        [models[0], models[1], User(id: 4, name: "Blob, IV")]
      )
    }

    // Concatenation with other collection/sequence types
    do {
      let slicePlusArray: Slice<IdentifiedArrayOf<User>> =
        identifiedModels.prefix(1) + [models[2]]
      XCTAssertEqual(Array(slicePlusArray), [models[0], models[2]])

      let slicePlusArraySlice: Slice<IdentifiedArrayOf<User>> =
        identifiedModels.prefix(1) + models.suffix(1)
      XCTAssertEqual(Array(slicePlusArraySlice), [models[0], models[2]])

      let slicePlusIdentifiedArray: Slice<IdentifiedArrayOf<User>> =
        identifiedModels.prefix(1) + identifiedModels
      XCTAssertEqual(Array(slicePlusIdentifiedArray), models)

      let slicePlusAnySequence: Slice<IdentifiedArrayOf<User>> =
        identifiedModels.prefix(1) + AnySequence([models[2]])
      XCTAssertEqual(Array(slicePlusAnySequence), [models[0], models[2]])

      let arrayPlusSlice: [User] = [models[2]] + identifiedModels.prefix(1)
      XCTAssertEqual(arrayPlusSlice, [models[2], models[0]])

      let arraySlicePlusSlice: ArraySlice<User> = models.suffix(1) + identifiedModels.prefix(1)
      XCTAssertEqual(Array(arraySlicePlusSlice), [models[2], models[0]])

      let identifiedArrayPlusSlice: IdentifiedArrayOf<User> =
        identifiedModels + identifiedModels.suffix(1)
      XCTAssertEqual(identifiedArrayPlusSlice, identifiedModels)

      let anySequencePlusSlice: Slice<IdentifiedArrayOf<User>> =
        AnySequence([models[2]]) + identifiedModels.prefix(1)
      XCTAssertEqual(Array(anySequencePlusSlice), [models[2], models[0]])
    }

    // Verify original array is untouched
    XCTAssertEqual(identifiedModels.elements, models)
  }

  func testSliceMutations() {
    let models = [
      User(id: 1, name: "Blob"),
      User(id: 2, name: "Blob, Jr."),
      User(id: 3, name: "Blob, Sr."),
    ]
    let identifiedModels = IdentifiedArrayOf(uniqueElements: models)

    // +=
    do {
      var slice = identifiedModels.prefix(1)
      slice += identifiedModels.suffix(1)
      XCTAssertEqual(Array(slice), [models[0], models[2]])

      var reversed = identifiedModels.suffix(1)
      reversed += identifiedModels.prefix(1)
      XCTAssertEqual(Array(reversed), [models[2], models[0]])

      reversed += AnySequence([models[1], User(id: 1, name: "Duplicate")])
      XCTAssertEqual(Array(reversed), [models[2], models[0], models[1]])
    }

    // append(_:) and append(contentsOf:) with COW verification
    do {
      var slice = identifiedModels.prefix(1)
      slice.append(models[2])
      XCTAssertEqual(Array(slice), [models[0], models[2]])

      let copy = slice
      slice.append(models[1])
      slice.append(User(id: 1, name: "Duplicate"))
      XCTAssertEqual(Array(slice), [models[0], models[2], models[1]])
      XCTAssertEqual(Array(copy), [models[0], models[2]])

      var suffixSlice = identifiedModels.suffix(1)
      suffixSlice.append(contentsOf: identifiedModels.prefix(1))
      XCTAssertEqual(Array(suffixSlice), [models[2], models[0]])
    }

    // insert(_:at:) and insert(contentsOf:at:)
    do {
      var slice = identifiedModels.prefix(1)
      slice.insert(models[2], at: slice.startIndex)
      XCTAssertEqual(Array(slice), [models[2], models[0]])

      var suffixSlice = identifiedModels.suffix(1)
      suffixSlice.insert(models[0], at: suffixSlice.startIndex)
      XCTAssertEqual(Array(suffixSlice), [models[0], models[2]])

      var suffixSliceAtEnd = identifiedModels.suffix(1)
      suffixSliceAtEnd.insert(models[0], at: suffixSliceAtEnd.endIndex)
      XCTAssertEqual(Array(suffixSliceAtEnd), [models[2], models[0]])

      var insertedContents = identifiedModels.suffix(1)
      insertedContents.insert(
        contentsOf: identifiedModels.prefix(1), at: insertedContents.startIndex)
      XCTAssertEqual(Array(insertedContents), [models[0], models[2]])
    }

    // replaceSubrange(_:with:) with Range and RangeExpression
    do {
      var slice = identifiedModels[1..<3]
      slice.replaceSubrange(1..<2, with: [models[0], User(id: 4, name: "Blob, IV")])
      XCTAssertEqual(Array(slice), [models[0], User(id: 4, name: "Blob, IV"), models[2]])

      var closedRangeSlice = identifiedModels[1..<3]
      closedRangeSlice.replaceSubrange(1...1, with: [models[0]])
      XCTAssertEqual(Array(closedRangeSlice), [models[0], models[2]])

      var partialRangeSlice = identifiedModels[1..<3]
      partialRangeSlice.replaceSubrange(2..., with: [models[0]])
      XCTAssertEqual(Array(partialRangeSlice), [models[1], models[0]])

      var upToSlice = identifiedModels[1..<3]
      upToSlice.replaceSubrange(..<2, with: [models[0]])
      XCTAssertEqual(Array(upToSlice), [models[0], models[2]])

      var throughSlice = identifiedModels[1..<3]
      throughSlice.replaceSubrange(...1, with: [models[0]])
      XCTAssertEqual(Array(throughSlice), [models[0], models[2]])

      var dedupSlice = identifiedModels.prefix(2)
      dedupSlice.replaceSubrange(0..<1, with: [User(id: 2, name: "Updated")])
      XCTAssertEqual(Array(dedupSlice), [User(id: 2, name: "Updated")])

      var emptySlice = identifiedModels[2..<2]
      emptySlice.replaceSubrange(2..<2, with: [models[2], models[0]])
      XCTAssertEqual(Array(emptySlice), [models[2], models[0]])
    }

    // removeFirst / removeLast / removeAll(keepingCapacity:) followed by append / insert
    do {
      var slice = identifiedModels[...]
      let first = slice.removeFirst()
      slice.append(first)
      XCTAssertEqual(Array(slice), [models[1], models[2], models[0]])

      let last = slice.removeLast()
      slice.insert(last, at: slice.startIndex)
      XCTAssertEqual(Array(slice), models)

      var suffixSlice = identifiedModels.suffix(1)
      suffixSlice.removeAll(keepingCapacity: true)
      suffixSlice.append(models[0])
      XCTAssertEqual(Array(suffixSlice), [models[0]])
    }

    // Identifiable element using a custom id key path
    do {
      struct AlternateIDModel: Equatable, Identifiable {
        let id: Int
        let alternateID: Int
      }
      let alternateModels = [
        AlternateIDModel(id: 10, alternateID: 1),
        AlternateIDModel(id: 20, alternateID: 2),
        AlternateIDModel(id: 30, alternateID: 3),
      ]
      let alternateArray = IdentifiedArray(uniqueElements: alternateModels, id: \.alternateID)

      let combined = alternateArray.prefix(1) + alternateArray.suffix(1)
      XCTAssertEqual(Array(combined), [alternateModels[0], alternateModels[2]])
      XCTAssertEqual(combined.base.id, \.alternateID)
      XCTAssertEqual(combined.base[id: 1], alternateModels[0])
      XCTAssertEqual(combined.base[id: 3], alternateModels[2])
      XCTAssertNil(combined.base[id: 10])
    }

    // Non-Identifiable IdentifiedArray with custom id key path remains unaffected
    do {
      struct CustomModel: Equatable {
        let value: Int
        var label: String
      }
      let customModels = [
        CustomModel(value: 1, label: "one"),
        CustomModel(value: 2, label: "two"),
        CustomModel(value: 3, label: "three"),
      ]
      let customArray = IdentifiedArray(uniqueElements: customModels, id: \.value)

      let combined: [CustomModel] = customArray.prefix(1) + customArray.suffix(1)
      XCTAssertEqual(combined, [customModels[0], customModels[2]])
    }

    // Non-IdentifiedArray Slice remains unaffected
    do {
      let rawSlice1 = Slice(base: [1, 2, 3], bounds: 0..<1)
      let rawSlice2 = Slice(base: [1, 2, 3], bounds: 2..<3)
      XCTAssertEqual(Array(rawSlice1 + rawSlice2), [1, 3])
    }
  }

  #if os(iOS) || os(macOS) || os(tvOS) || os(watchOS)
    func testIdentifiedArrayComparatorSort() {
      struct Item: Identifiable {
        let id: Int
      }
      var items: IdentifiedArrayOf<Item> = [Item(id: 3), Item(id: 2), Item(id: 1)]
      items.sort(using: KeyPathComparator(\.id))
      XCTAssertEqual([1, 2, 3], items.map(\.id))
    }
  #endif
}
