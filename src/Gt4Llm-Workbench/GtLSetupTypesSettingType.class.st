"
I am the type of the setting that lists the setup types a workbench offers for one agent kind (claudeSignInTypes, codexSignInTypes): their form choice names, in the order of the offer, so the first is the type of a new request. The kind names its types in my texts (setupTypeNoun: sign-in type for Codex, Claude settings type for Claude Code), and settings.json keeps each type by its offerSettingName (agentFolder for None, which older managers know). I keep a name from settings.json that the kind does not know (from a newer workbench, say) but ignore it; a typed name the kind does not know is refused, and so is a list without a type the kind knows. The Settings view shows me as one checkbox per type the kind knows (GtLSetupTypesEditorElement).
"
Class {
	#name : 'GtLSetupTypesSettingType',
	#superclass : 'GtLSettingType',
	#instVars : [
		'agentKindClass'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLSetupTypesSettingType class >> agentKind: anAgentKindClass [
	^ self new setAgentKind: anAgentKindClass
]

{ #category : 'accessing' }
GtLSetupTypesSettingType >> agentKindClass [
	^ agentKindClass
]

{ #category : 'accessing' }
GtLSetupTypesSettingType >> editorElementClass [
	^ GtLSetupTypesEditorElement
]

{ #category : 'converting' }
GtLSetupTypesSettingType >> jsonOf: theNames [
	"A type keeps the name older managers know it by (offerSettingName)."

	^ (theNames collect: [ :each | agentKindClass offerSettingNameOf: each ])
		asArray
]

{ #category : 'accessing' }
GtLSetupTypesSettingType >> knownNames [
	^ agentKindClass setupTypeClasses collect: [ :each | each new formChoice ]
]

{ #category : 'accessing' }
GtLSetupTypesSettingType >> name [
	^ agentKindClass setupTypesNoun
]

{ #category : 'private' }
GtLSetupTypesSettingType >> namesOf: theStrings [
	"An older name of a setup type (setupTypeAliases) reads as the type's current name, and a name that comes twice counts once."

	^ agentKindClass
		currentSetupTypeNamesOf: (theStrings collect: [ :each | each asSymbol ])
]

{ #category : 'converting' }
GtLSetupTypesSettingType >> problemOfJson: anObject [
	anObject ifNil: [ ^ nil ].
	(anObject isArray and: [ anObject allSatisfy: [ :each | each isString ] ])
		ifFalse: [ ^ 'not a list of ' , agentKindClass setupTypesNoun ].
	^ self refusalOf: (self namesOf: anObject)
]

{ #category : 'private' }
GtLSetupTypesSettingType >> refusalOf: theNames [
	"At least one name of a type the agent kind knows."

	(theNames anySatisfy: [ :each | self knownNames includes: each ])
		ifTrue: [ ^ nil ].
	^ 'at least one ' , agentKindClass setupTypeNoun , ' of '
		, agentKindClass formLabel , ': ' , (', ' join: self knownNames)
]

{ #category : 'initialization' }
GtLSetupTypesSettingType >> setAgentKind: anAgentKindClass [
	agentKindClass := anAgentKindClass
]

{ #category : 'printing' }
GtLSetupTypesSettingType >> textOf: theNames [
	^ ', ' join: (theNames collect: [ :each | each asString ])
]

{ #category : 'parsing' }
GtLSetupTypesSettingType >> valueFrom: aString [
	^ self valueFrom: aString keeping: #()
]

{ #category : 'parsing' }
GtLSetupTypesSettingType >> valueFrom: aString keeping: theKeptNames [
	"Names separated by commas, spaces or lines, each once, in their order; an older name of a type reads as its current one. A typed name the agent kind does not know is refused, unless the setting keeps it already (read from settings.json, written by a newer workbench, say)."

	| theNames theUnknown |
	theNames := self namesOf: (aString substrings: ', ' , String crlf , String tab).
	theUnknown := theNames
			reject: [ :each | (self knownNames includes: each) or: [ theKeptNames includes: each ] ].
	theUnknown
		ifNotEmpty: [ self
				error: 'no ' , agentKindClass setupTypeNoun , ' is named ' , (', ' join: theUnknown)
						, ': choose among ' , (', ' join: self knownNames) ].
	(self refusalOf: theNames) ifNotNil: [ :aReason | self error: aReason ].
	^ theNames
]

{ #category : 'converting' }
GtLSetupTypesSettingType >> valueOfJson: anObject [
	^ anObject ifNotNil: [ :theNames | self namesOf: theNames ]
]
