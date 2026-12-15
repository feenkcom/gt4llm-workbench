"
I am a control channel to a fake image: I answer its identity, record the sources sent to me, quit the fake image when asked, or hang.
"
Class {
	#name : 'GtLFakeControlChannel',
	#superclass : 'GtLControlChannel',
	#instVars : [
		'runner',
		'process',
		'evaluations'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLFakeControlChannel >> evaluations [
	^ evaluations
]

{ #category : 'private' }
GtLFakeControlChannel >> open [
	process := runner imageHoldingPort: port.
	process ifNil: [ self error: 'connection refused on port ' , port printString ]
]

{ #category : 'private' }
GtLFakeControlChannel >> primitiveEvaluate: aSourceString [
	process isHanging ifTrue: [ (Delay forSeconds: 30) wait ].
	evaluations add: aSourceString.
	(aSourceString includesSubstring: 'Smalltalk session id asString')
		ifTrue: [ ^ process vmSessionId , '|' , process imageDirectory ].
	((aSourceString includesSubstring: 'andQuit: true')
		and: [ runner imageBehavior ~= #savesSlowly ])
		ifTrue: [ runner crash: process identity ].
	^ runner evaluationResultFor: aSourceString
]

{ #category : 'private' }
GtLFakeControlChannel >> releaseConnection [
	process := nil
]

{ #category : 'initialization' }
GtLFakeControlChannel >> setRunner: aFakeProcessRunner [
	runner := aFakeProcessRunner.
	evaluations := OrderedCollection new
]
