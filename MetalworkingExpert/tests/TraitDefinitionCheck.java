import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import zombie.characters.skills.PerkFactory;
import zombie.characters.traits.CharacterTraitDefinition;
import zombie.scripting.objects.CharacterTrait;
import zombie.scripting.objects.CharacterTraitDefinitionScript;

public final class TraitDefinitionCheck {
    public static void main(String[] args) throws Exception {
        if (args.length != 1) {
            throw new IllegalArgumentException("Provide the MetalworkingExpert.txt path");
        }

        Path scriptPath = Path.of(args[0]).toAbsolutePath().normalize();
        String scriptText = Files.readString(scriptPath, StandardCharsets.UTF_8);

        int declarationStart = scriptText.indexOf("character_trait_definition");
        int bodyStart = scriptText.indexOf('{', declarationStart);
        if (declarationStart < 0 || bodyStart < 0) {
            throw new IllegalStateException("Trait definition block not found");
        }

        int depth = 0;
        int bodyEnd = -1;
        for (int i = bodyStart; i < scriptText.length(); i++) {
            char value = scriptText.charAt(i);
            if (value == '{') {
                depth++;
            } else if (value == '}') {
                depth--;
                if (depth == 0) {
                    bodyEnd = i;
                    break;
                }
            }
        }
        if (bodyEnd < 0) {
            throw new IllegalStateException("Unbalanced trait definition block");
        }

        String traitBlock = scriptText.substring(declarationStart, bodyEnd + 1);
        CharacterTraitDefinition.reset();
        CharacterTrait trait = CharacterTrait.register("MetalworkingExpert:metalworkingexpert");
        CharacterTraitDefinitionScript parser = new CharacterTraitDefinitionScript();
        parser.Load("MetalworkingExpert:metalworkingexpert", traitBlock);

        CharacterTraitDefinition definition = CharacterTraitDefinition.getCharacterTraitDefinition(trait);
        if (definition == null) {
            throw new IllegalStateException("Native parser did not create a runtime trait definition");
        }
        if (definition.getCost() != 4) {
            throw new IllegalStateException("Native parser returned the wrong cost: " + definition.getCost());
        }
        if (definition.isDisabledInMultiplayer()) {
            throw new IllegalStateException("Native parser disabled the trait in multiplayer");
        }
        if (definition.getXpBoosts().size() != 1
                || !Integer.valueOf(1).equals(definition.getXpBoosts().get(PerkFactory.Perks.MetalWelding))) {
            throw new IllegalStateException("Native parser did not produce MetalWelding=1 only");
        }
        if (!definition.getGrantedRecipes().isEmpty() || !definition.getGrantedTraits().isEmpty()) {
            throw new IllegalStateException("Native parser found unexpected granted content");
        }

        System.out.println("OK native trait definition: cost=4, MetalWelding=1, no grants");
    }
}
