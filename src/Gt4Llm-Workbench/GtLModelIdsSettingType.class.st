"
I am the type of the setting that gives a model id to each model family, for Bedrock.

Typed, it is `family=id` pairs separated by commas (`opus=<id>, sonnet=<id>`); in `settings.json` it is a JSON object.

{{gtClass:GtLBedrockClaudeSetup}} reads and prints the pairs; an empty text leaves the default ids of the region.
"
Class {
	#name : 'GtLModelIdsSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLModelIdsSettingType >> name [
	^ 'model ids'
]

{ #category : 'converting' }
GtLModelIdsSettingType >> problemOfJson: anObject [
	(anObject isNil
		or: [ anObject isDictionary
				and: [ anObject associations
						allSatisfy: [ :each | each key isString and: [ each value isString ] ] ] ])
		ifTrue: [ ^ nil ].
	^ 'not a model id for each model family'
]

{ #category : 'printing' }
GtLModelIdsSettingType >> textOf: aDictionary [
	^ GtLBedrockClaudeSetup textOfModelIds: aDictionary
]

{ #category : 'parsing' }
GtLModelIdsSettingType >> valueFrom: aString [
	^ (GtLBedrockClaudeSetup modelIdsFromText: aString) ifEmpty: [ nil ]
]

{ #category : 'converting' }
GtLModelIdsSettingType >> valueOfJson: anObject [
	^ anObject
		ifNotNil: [ (GtLBedrockClaudeSetup normalizedModelIds: anObject) ifEmpty: [ nil ] ]
]
