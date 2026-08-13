import 'package:equatable/equatable.dart';
import 'package:jmap_dart_client/http/converter/id_converter.dart';
import 'package:jmap_dart_client/jmap/core/id.dart';
import 'package:jmap_dart_client/jmap/mail/email/keyword_identifier.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:labels/converter/hex_color_nullable_converter.dart';
import 'package:labels/converter/keyword_identifier_nullable_converter.dart';
import 'package:labels/model/hex_color.dart';
import 'package:labels/model/label_origin.dart';

part 'label.g.dart';

@JsonSerializable(
  explicitToJson: true,
  includeIfNull: false,
  converters: [
    IdConverter(),
    HexColorNullableConverter(),
    KeywordIdentifierNullableConverter(),
  ],
)
class Label with EquatableMixin {
  final Id? id;
  final KeyWordIdentifier? keyword;
  final String? displayName;
  final HexColor? color;
  final String? description;
  final bool? readOnly;

  /// Client-side categorisation of this label's provenance.
  ///
  /// `null` means unknown / not yet classified (backward-compatible default).
  /// Labels deserialised from the server (`Label/get` response) always have
  /// `origin == null` until the client enriches them; use [LabelOrigin.user]
  /// when building labels from `labelController.labels`.
  @JsonKey(includeFromJson: false, includeToJson: false)
  final LabelOrigin? origin;

  Label({
    this.id,
    this.keyword,
    this.displayName,
    this.color,
    this.description,
    this.readOnly,
    this.origin,
  });

  factory Label.fromJson(Map<String, dynamic> json) => _$LabelFromJson(json);

  Map<String, dynamic> toJson() => _$LabelToJson(this);

  @override
  List<Object?> get props => [
    id,
    keyword,
    displayName,
    color,
    description,
    readOnly,
    // origin is intentionally excluded from Equatable props:
    // two Label objects representing the same server label must be equal
    // regardless of whether the client has classified their origin yet.
  ];
}
