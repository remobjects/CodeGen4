// Regression guards for the declaration previews shown for imported FX references.
// Preserve enough of each signature to read the API, including foreign type shapes.
namespace CodeGen4.Tests;

uses
  RemObjects.CodeGen4,
  RemObjects.Elements.EUnit;

type
  MythPreviewTests = public class(Test)
  private

    method GeneratePreview(aUnit: CGCodeUnit): String;
    begin
      var lGenerator := new CGMythCodeGenerator;
      result := lGenerator.GenerateUnit(aUnit) definitionOnly(true);
      Assert.IsFalse(result.Contains('not implemented'));
    end;

  public

    // Positive guard for explicit enum values, the alias target and nested struct members.
    method PreviewPreservesImportedTypes;
    begin
      var lUnit := new CGCodeUnit('Preview');
      var lState := new CGEnumTypeDefinition('MatchState');
      lState.BaseType := CGPredefinedTypeReference.Int16;
      lState.Members.Add(new CGEnumValueDefinition('Cancelled', new CGIntegerLiteralExpression(-3)));
      lState.Members.Add(new CGEnumValueDefinition('Complete', new CGIntegerLiteralExpression(12)));
      lUnit.Types.Add(lState);
      lUnit.Types.Add(new CGTypeAliasDefinition('PlayerID', CGPredefinedTypeReference.UInt64));

      var lMatch := new CGClassTypeDefinition('Match');
      var lScore := new CGStructTypeDefinition('Score');
      lScore.Members.Add(new CGFieldDefinition('points', CGPredefinedTypeReference.Int32));
      lMatch.Members.Add(new CGNestedTypeDefinition(lScore));
      lMatch.Members.Add(new CGNestedTypeDefinition(new CGTypeAliasDefinition('PhotoSize', new CGNamedTypeReference('GKPhotoSize'))));
      lUnit.Types.Add(lMatch);

      var lPreview := GeneratePreview(lUnit);
      Assert.IsTrue(lPreview.Contains('type MatchState: public enum of Int16!'));
      Assert.IsTrue(lPreview.Contains('Cancelled = -3'));
      Assert.IsTrue(lPreview.Contains('Complete = 12'));
      Assert.IsTrue(lPreview.Contains('// alias PlayerID = UInt64!'));
      Assert.IsTrue(lPreview.Contains('  // alias PhotoSize = GKPhotoSize?'));
      Assert.IsTrue(lPreview.Contains('type Match:'));
      Assert.IsTrue(lPreview.Contains('Score'));
      Assert.IsTrue(lPreview.Contains('points: Int32!'));
    end;

    // Positive guard for both named blocks and anonymous callbacks in imported methods.
    method PreviewPreservesCallbackSignatures;
    begin
      var lUnit := new CGCodeUnit('Preview');
      var lFilter := new CGBlockTypeDefinition('PlayerFilter');
      lFilter.Parameters.Add(new CGParameterDefinition('rank', CGPredefinedTypeReference.Int32));
      lFilter.ReturnType := CGPredefinedTypeReference.Boolean;
      lUnit.Types.Add(lFilter);

      var lCompletion := new CGBlockTypeDefinition('__AnonymousType');
      lCompletion.Parameters.Add(new CGParameterDefinition('count', CGPredefinedTypeReference.UInt32));
      var lLoad := new CGMethodDefinition('LoadPlayers');
      lLoad.Parameters.Add(new CGParameterDefinition('completion', new CGInlineBlockTypeReference(lCompletion)));
      var lMatch := new CGClassTypeDefinition('Match');
      lMatch.Members.Add(lLoad);
      lUnit.Types.Add(lMatch);

      var lPreview := GeneratePreview(lUnit);
      Assert.IsTrue(lPreview.Contains('type PlayerFilter:'));
      Assert.IsTrue(lPreview.Contains('block(_rank: Int32!): Boolean!'));
      Assert.IsTrue(lPreview.Contains('method LoadPlayers('));
      Assert.IsTrue(lPreview.Contains('borrowed _completion: Callback1?'));
      Assert.IsTrue(lPreview.Contains('type Callback1: public block(_count: UInt32!);'));
    end;

    method CallbackNamesAreUniqueAndLocalToTheUnit;
    begin
      var lGenerator := new CGMythCodeGenerator;
      var lUnit := new CGCodeUnit('Preview');
      lUnit.Types.Add(new CGClassTypeDefinition('Callback1'));
      var lMatch := new CGClassTypeDefinition('Match');
      var lLoad := new CGMethodDefinition('Load');
      var lFirst := new CGInlineBlockTypeReference(new CGBlockTypeDefinition(''));
      var lOther := new CGInlineBlockTypeReference(new CGBlockTypeDefinition(''));
      lLoad.Parameters.Add(new CGParameterDefinition('first', lFirst));
      lLoad.Parameters.Add(new CGParameterDefinition('other', lOther.NotNullable));
      lMatch.Members.Add(lLoad);
      lUnit.Types.Add(lMatch);

      var lPreview := lGenerator.GenerateUnit(lUnit) definitionOnly(true);
      Assert.IsTrue(lPreview.Contains('borrowed _first: Callback2?, borrowed _other: Callback2!'));
      Assert.IsTrue(lPreview.Contains('type Callback2: public block();'));
      Assert.IsFalse(lPreview.Contains('Callback3'));
      Assert.IsFalse(lGenerator.GenerateMemberDefinition(lLoad) &type(lMatch) &unit(nil).Contains('Callback2'));
      var lNext := new CGCodeUnit('Other');
      lNext.Types.Add(lMatch);
      lPreview := lGenerator.GenerateUnit(lNext) definitionOnly(true);
      Assert.IsTrue(lPreview.Contains('type Callback1: public block();'));
      Assert.IsFalse(lPreview.Contains('Callback2'));
    end;

    method PreviewPreservesPropertyAndIndexerAccess;
    begin
      var lUnit := new CGCodeUnit('Preview');
      var lMatch := new CGClassTypeDefinition('Match');
      var lCount := new CGPropertyDefinition('Count', CGPredefinedTypeReference.Int32);
      lCount.GetExpression := new CGIntegerLiteralExpression(5);
      lMatch.Members.Add(lCount);
      var lItem := new CGPropertyDefinition('Item', CGPredefinedTypeReference.UInt32);
      lItem.Parameters.Add(new CGParameterDefinition('index', CGPredefinedTypeReference.Int32));
      lItem.Default := true;
      lMatch.Members.Add(lItem);
      lUnit.Types.Add(lMatch);

      var lPreview := GeneratePreview(lUnit);
      Assert.IsTrue(lPreview.Contains('property Count: Int32! { read; }'));
      Assert.IsTrue(lPreview.Contains('default indexer Item[_index: Int32!]: UInt32! { read; write; }'));
      Assert.IsFalse(lPreview.Contains('return 5'));
    end;

  end;
end.
