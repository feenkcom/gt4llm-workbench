"
I am one model a Claude setup offers in the New session form: the value passed to Claude Code (an alias or an id; none for the setup's default), its label, the context window it has without the 1M choice, used to estimate the context used of a Terminal run, and whether it is known to support ultracode.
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
