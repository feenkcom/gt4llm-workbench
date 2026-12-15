"
I am the type of the setting that lists the setup types a workbench offers for one agent kind (claudeSignInTypes, codexSignInTypes): their form choice names, in the order of the offer, so the first is the type of a new request. The kind names its types in my texts (signInTypeNoun: sign-in type for Codex, Claude settings type for Claude Code), and settings.json keeps each type by its offerSettingName (agentFolder for None, which older managers know). I keep a name from settings.json that the kind does not know (from a newer workbench, say) but ignore it; a typed name the kind does not know is refused, and so is a list without a type the kind knows. The Settings view shows me as one checkbox per type the kind knows (GtLSignInTypesEditorElement).
"
Class {
	#name : 'GtLSignInTypesSettingType',
	#superclass : 'GtLSettingType',
	#instVars : [
		'agentKindClass'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLSignInTypesSettingType class >> agentKind: anAgentKindClass [
	^ self new setAgentKind: anAgentKindClass
]

{ #category : 'accessing' }
GtLSignInTypesSettingType >> agentKindClass [
	^ agentKindClass
]

{ #category : 'accessing' }
GtLSignInTypesSettingType >> editorElementClass [
	^ GtLSignInTypesEditorElement
]

{ #category : 'converting' }
GtLSignInTypesSettingType >> jsonOf: theNames [
	"A type keeps the name older managers know it by (offerSettingName)."

	^ (theNames collect: [ :each | agentKindClass offerSettingNameOf: each ])
		asArray
]

{ #category : 'accessing' }
GtLSignInTypesSettingType >> knownNames [
	^ agentKindClass signInTypeClasses collect: [ :each | each new formChoice ]
]

{ #category : 'accessing' }
GtLSignInTypesSettingType >> name [
	^ agentKindClass signInTypesNoun
]

{ #category : 'private' }
GtLSignInTypesSettingType >> namesOf: theStrings [
	"An older name of a sign-in type (signInTypeAliases) reads as the type's current name, and a name that comes twice counts once."

	^ agentKindClass
		currentSignInTypeNamesOf: (theStrings collect: [ :each | each asSymbol ])
]

{ #category : 'converting' }
GtLSignInTypesSettingType >> problemOfJson: anObject [
	anObject ifNil: [ ^ nil ].
	(anObject isArray and: [ anObject allSatisfy: [ :each | each isString ] ])
		ifFalse: [ ^ 'not a list of ' , agentKindClass signInTypesNoun ].
	^ self refusalOf: (self namesOf: anObject)
]

{ #category : 'private' }
GtLSignInTypesSettingType >> refusalOf: theNames [
	"At least one name of a type the agent kind knows."

	(theNames anySatisfy: [ :each | self knownNames includes: each ])
		ifTrue: [ ^ nil ].
	^ 'at least one ' , agentKindClass signInTypeNoun , ' of '
		, agentKindClass formLabel , ': ' , (', ' join: self knownNames)
]

{ #category : 'initialization' }
GtLSignInTypesSettingType >> setAgentKind: anAgentKindClass [
	agentKindClass := anAgentKindClass
]

{ #category : 'printing' }
GtLSignInTypesSettingType >> textOf: theNames [
	^ ', ' join: (theNames collect: [ :each | each asString ])
]

{ #category : 'parsing' }
GtLSignInTypesSettingType >> valueFrom: aString [
	^ self valueFrom: aString keeping: #()
]

{ #category : 'parsing' }
GtLSignInTypesSettingType >> valueFrom: aString keeping: theKeptNames [
	"Names separated by commas, spaces or lines, each once, in their order; an older name of a type reads as its current one. A typed name the agent kind does not know is refused, unless the setting keeps it already (read from settings.json, written by a newer workbench, say)."

	| theNames theUnknown |
	theNames := self namesOf: (aString substrings: ', ' , String crlf , String tab).
	theUnknown := theNames
			reject: [ :each | (self knownNames includes: each) or: [ theKeptNames includes: each ] ].
	theUnknown
		ifNotEmpty: [ self
				error: 'no ' , agentKindClass signInTypeNoun , ' is named ' , (', ' join: theUnknown)
						, ': choose among ' , (', ' join: self knownNames) ].
	(self refusalOf: theNames) ifNotNil: [ :aReason | self error: aReason ].
	^ theNames
]

{ #category : 'converting' }
GtLSignInTypesSettingType >> valueOfJson: anObject [
	^ anObject ifNotNil: [ :theNames | self namesOf: theNames ]
]
