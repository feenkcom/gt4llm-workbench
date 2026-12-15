"
I am a startup step given as the source of a one-argument block (the startup run). Clients use me for their own startup steps (for example: turning off connections to outside systems).
"
Class {
	#name : 'GtLBlockStartupStep',
	#superclass : 'GtLStartupStep',
	#instVars : [
		'label',
		'source',
		'fatal'
	],
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLBlockStartupStep class >> jsonType [
	^ 'block'
]

{ #category : 'instance creation' }
GtLBlockStartupStep class >> label: aLabel source: aBlockSource [
	^ self new
		label: aLabel;
		source: aBlockSource;
		yourself
]

{ #category : 'accessing' }
GtLBlockStartupStep >> beBestEffort [
	fatal := false
]

{ #category : 'accessing' }
GtLBlockStartupStep >> isFatal [
	^ fatal ifNil: [ true ]
]

{ #category : 'accessing' }
GtLBlockStartupStep >> label [
	^ label ifNil: [ 'Block step' ]
]

{ #category : 'accessing' }
GtLBlockStartupStep >> label: aString [
	label := aString
]

{ #category : 'converting' }
GtLBlockStartupStep >> readSpecParameters: aDictionary [
	label := aDictionary at: 'label' ifAbsent: [ nil ].
	source := aDictionary at: 'source' ifAbsent: [ '[ :aRun | ]' ].
	fatal := aDictionary at: 'fatal' ifAbsent: [ true ]
]

{ #category : 'running' }
GtLBlockStartupStep >> runIn: aStartupRun [
	(Smalltalk compiler evaluate: source) value: aStartupRun
]

{ #category : 'accessing' }
GtLBlockStartupStep >> source [
	^ source
]

{ #category : 'accessing' }
GtLBlockStartupStep >> source: aString [
	source := aString
]

{ #category : 'converting' }
GtLBlockStartupStep >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'label' put: self label;
		at: 'source' put: source;
		at: 'fatal' put: self isFatal
]
