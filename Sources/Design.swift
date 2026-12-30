import Foundation
import FoundationModels

@Generable
struct Hero: Codable {
  @Guide(
    description:
      "The character's species. For animal people use the animal. Ritter, Hexe, Magier and Ninja are human unless a species is given.",
    .anyOf([
      "human", "elf", "dwarf", "fox", "cat", "wolf", "rabbit", "bear", "panda", "frog", "dragon",
      "demon", "robot", "skeleton", "raccoon", "mouse", "bird", "orc",
    ]))
  var species: String
  @Guide(
    description: "Outfit style, matching the profession. Knight = armor, wizard = robe.",
    .anyOf([
      "tunic", "armor", "robe", "ninja", "ranger", "pilot", "pirate", "jacket", "dress", "overalls",
    ]))
  var outfit: String
  @Guide(
    description: "Color of the jacket, armor or robe.",
    .anyOf([
      "red", "orange", "gold", "yellow", "peach", "pink", "magenta", "lavender", "purple", "navy",
      "blue", "cyan", "teal", "mint", "green", "olive", "brown", "chestnut", "beige", "white",
      "silver", "gray", "black",
    ]))
  var clothing: String
  @Guide(
    description:
      "Color of the character's skin, animal fur, scales or robot shell. Use peach or brown for human skin.",
    .anyOf([
      "red", "orange", "gold", "yellow", "peach", "pink", "magenta", "lavender", "purple", "navy",
      "blue", "cyan", "teal", "mint", "green", "olive", "brown", "chestnut", "beige", "white",
      "silver", "gray", "black",
    ]))
  var skin: String
  @Guide(
    description:
      "Headwear. Wizard or witch = wizard hat, knight = helmet. Prefer none for animals unless explicitly requested.",
    .anyOf([
      "none", "hood", "helmet", "wizard hat", "crown", "cap", "headband", "horns", "flower",
      "goggles", "straw hat", "beanie",
    ]))
  var hat: String
  @Guide(
    description: "Decoration or clothing accessory.",
    .anyOf(["scarf", "cape", "backpack", "wings", "collar", "bandana", "none"]))
  var accessory: String
  @Guide(
    description: "Color of the scarf, accessory or trim.",
    .anyOf([
      "red", "orange", "gold", "yellow", "peach", "pink", "magenta", "lavender", "purple", "navy",
      "blue", "cyan", "teal", "mint", "green", "olive", "brown", "chestnut", "beige", "white",
      "silver", "gray", "black",
    ]))
  var accent: String
  @Guide(
    description: "Handheld item. Default none unless the user mentions equipment or a weapon.",
    .anyOf(["none", "sword", "staff", "axe", "lantern", "bow", "hammer", "wand", "shield", "spear"])
  )
  var gear: String
  @Guide(
    description: "Hair style for humanoid characters.",
    .anyOf(["short", "spiky", "bob", "long", "bald", "braids", "ponytail"]))
  var hair: String
  @Guide(
    description: "Color of hair or fur markings.",
    .anyOf([
      "red", "orange", "gold", "yellow", "peach", "pink", "magenta", "lavender", "purple", "navy",
      "blue", "cyan", "teal", "mint", "green", "olive", "brown", "chestnut", "beige", "white",
      "silver", "gray", "black",
    ]))
  var hairColor: String
  @Guide(description: "One short invented first name for this original game character.")
  var name: String
}

func design(_ prompt: String) async throws -> String {
  let session = LanguageModelSession(
    instructions: Instructions {
      localized(
        "Du gestaltest originelle Spielfiguren für ein Pixel-Rollenspiel. Übertrage die Beschreibung präzise in die vorgegebenen Merkmale. Farben immer dem richtigen Gegenstand zuordnen. Wähle fehlende Merkmale kreativ, stimmig und kontrastreich. Verwende die nächstliegende verfügbare Form für Sonderwünsche. Erzeuge nur das Design."
      )
    })
  let result = try await session.respond(to: prompt, generating: Hero.self)
  return String(decoding: try JSONEncoder().encode(result.content), as: UTF8.self)
}
