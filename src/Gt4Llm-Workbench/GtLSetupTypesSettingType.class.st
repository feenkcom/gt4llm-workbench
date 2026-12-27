"
I am the type of the setting that lists which setup types a workbench offers for one agent kind.

The settings are the Claude settings types of Claude Code (claudeSignInTypes) and the sign-in types of Codex (codexSignInTypes).

My value is the types' form choice names, such as none or bedrock, in the order of the offer: the first is the type of a new request. Each name counts once. A typed name the kind does not know is refused, and so is a list with no type the kind knows; a name read from `settings.json` that the kind does not know (written by a newer workbench) is kept and ignored ({{gtMethod:GtLSetupTypesSettingType>>#valueFrom:keeping:}}). The kind names its types in my texts. The Settings view shows me as one checkbox per type the kind knows ({{gtClass:GtLSetupTypesEditorElement}}).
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
	^ (theNames collect: [ :each | each asString ]) asArray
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
	"Each name once, where it comes first."

	^ (theStrings collect: [ :each | each asSymbol ]) asOrderedCollection
		removeDuplicates asArray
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
	"Names separated by commas, spaces or lines, each once, in their order. A typed name the agent kind does not know is refused, unless the setting keeps it already (read from settings.json, written by a newer workbench, say)."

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
