"
I am one model a Claude setup offers in the New session form and in the header: an alias such as opus, or none for the setup's default.

{{gtMethod:GtLClaudeSetup>>#modelChoices}} lists us. Besides the value passed to Claude Code (--model) and my label, I keep the context window the model has without the 1M choice, an editable estimate for the context of a run that no ACP session reports ({{gtMethod:GtLClaudeCodeAgentKind>>#estimatedContextUsageOf:settings:}}), and whether ultracode is known to be offered for the model, so that a note warns otherwise. {{gtMethod:GtLClaudeModelChoice>>#matches:}} tells whether a model id names my alias; {{gtMethod:GtLClaudeSetup>>#modelChoiceFor:}} takes the choice of an alias itself before one whose alias is only part of the name, so opusplan is not opus.
"
Class {
	#name : 'GtLClaudeModelChoice',
	#superclass : 'Object',
	#instVars : [
		'value',
		'label',
		'defaultContextWindow',
		'supportsUltracode'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeModelChoice class >> value: aStringOrNil label: aLabel defaultContextWindow: anInteger supportsUltracode: aBoolean [
	^ self new
		setValue: aStringOrNil
		label: aLabel
		defaultContextWindow: anInteger
		supportsUltracode: aBoolean
]

{ #category : 'accessing' }
GtLClaudeModelChoice >> defaultContextWindow [
	^ defaultContextWindow
]

{ #category : 'testing' }
GtLClaudeModelChoice >> isNamedBy: aModelIdOrAlias [
	"My alias itself, with or without the 1M suffix; matches: also takes the ids that name my alias."

	(value isNil or: [ aModelIdOrAlias isNil ]) ifTrue: [ ^ false ].
	^ (aModelIdOrAlias copyReplaceAll: '[1m]' with: '') asLowercase = value
]

{ #category : 'accessing' }
GtLClaudeModelChoice >> label [
	^ label
]

{ #category : 'testing' }
GtLClaudeModelChoice >> matches: aModelIdOrAlias [
	"An alias matches itself and every id that names it (opus matches claude-opus-4-7[1m])."

	| aName |
	(value isNil or: [ aModelIdOrAlias isNil ]) ifTrue: [ ^ false ].
	aName := (aModelIdOrAlias copyReplaceAll: '[1m]' with: '') asLowercase.
	^ aName = value or: [ aName includesSubstring: value ]
]

{ #category : 'printing' }
GtLClaudeModelChoice >> printOn: aStream [
	aStream nextPutAll: label
]

{ #category : 'initialization' }
GtLClaudeModelChoice >> setValue: aStringOrNil label: aLabel defaultContextWindow: anInteger supportsUltracode: aBoolean [
	value := aStringOrNil.
	label := aLabel.
	defaultContextWindow := anInteger.
	supportsUltracode := aBoolean
]

{ #category : 'testing' }
GtLClaudeModelChoice >> supportsUltracode [
	^ supportsUltracode
]

{ #category : 'accessing' }
GtLClaudeModelChoice >> value [
	^ value
]
