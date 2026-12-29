"
I am a startup step given as the source of a block, for a client's own step.

My source is a one-argument block that is evaluated with the {{gtClass:GtLAgentImageStartup}} (for example, to turn off connections to outside systems); it is plain data in the spec, so a client needs no class in the agent image for it, and the plan the journal records keeps the source. I am fatal unless {{gtMethod:GtLBlockStartupAction>>#beBestEffort}} was sent or the record says fatal false.
"
Class {
	#name : 'GtLBlockStartupAction',
	#superclass : 'GtLStartupAction',
	#instVars : [
		'label',
		'source',
		'fatal'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLBlockStartupAction class >> jsonType [
	^ 'block'
]

{ #category : 'instance creation' }
GtLBlockStartupAction class >> label: aLabel source: aBlockSource [
	^ self new
		label: aLabel;
		source: aBlockSource;
		yourself
]

{ #category : 'accessing' }
GtLBlockStartupAction >> beBestEffort [
	fatal := false
]

{ #category : 'accessing' }
GtLBlockStartupAction >> isFatal [
	^ fatal ifNil: [ true ]
]

{ #category : 'accessing' }
GtLBlockStartupAction >> label [
	^ label ifNil: [ 'Block step' ]
]

{ #category : 'accessing' }
GtLBlockStartupAction >> label: aString [
	label := aString
]

{ #category : 'converting' }
GtLBlockStartupAction >> readSpecParameters: aDictionary [
	label := aDictionary at: 'label' ifAbsent: [ nil ].
	source := aDictionary at: 'source' ifAbsent: [ '[ :aRun | ]' ].
	fatal := aDictionary at: 'fatal' ifAbsent: [ true ]
]

{ #category : 'running' }
GtLBlockStartupAction >> runIn: anAgentImageStartup [
	(Smalltalk compiler evaluate: source) value: anAgentImageStartup
]

{ #category : 'accessing' }
GtLBlockStartupAction >> source [
	^ source
]

{ #category : 'accessing' }
GtLBlockStartupAction >> source: aString [
	source := aString
]

{ #category : 'converting' }
GtLBlockStartupAction >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'label' put: self label;
		at: 'source' put: source;
		at: 'fatal' put: self isFatal
]
