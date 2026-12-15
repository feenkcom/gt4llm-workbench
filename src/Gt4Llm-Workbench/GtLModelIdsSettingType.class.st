"
I am the type of a setting that maps model families to model ids: family=id pairs separated by commas in the editor (opus=<id>, sonnet=<id>), a JSON object in settings.json.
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
