"
I am a control channel to a fake agent image: the workbench evaluates its sources through me, and the fake processes answer them.

I stand for the {{gtClass:GtLPharoLinkControlChannel}} of a real agent image. I connect to the fake image that holds my port, and refuse the connection when none does or when its process ended (crashed, killed or quit), as a real channel to an ended image fails. {{gtMethod:GtLFakeControlChannel>>#primitiveEvaluate:}} records each source in {{gtMethod:GtLFakeControlChannel>>#evaluations}}, answers the image's identity itself, ends the fake image on a save-and-quit, waits when the image hangs, and leaves every other answer to {{gtMethod:GtLFakeWorkbenchProcesses>>#evaluationResultFor:}}, which an example or {{gtClass:GtLFakeAcpImage}} sets. {{gtClass:GtLFakeChannelConnector}} makes me; {{gtClass:GtLHoldingControlChannel}} subclasses me.
"
Class {
	#name : 'GtLFakeControlChannel',
	#superclass : 'GtLControlChannel',
	#instVars : [
		'processes',
		'process',
		'evaluations'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeControlChannel >> evaluations [
	^ evaluations
]

{ #category : 'private' }
GtLFakeControlChannel >> open [
	process := processes imageHoldingPort: port.
	process ifNil: [ self error: 'connection refused on port ' , port printString ]
]

{ #category : 'private' }
GtLFakeControlChannel >> primitiveEvaluate: aSourceString [
	(processes holds: process)
		ifFalse: [ ^ self
				error: 'connection refused: the image process on port ' , port printString , ' ended' ].
	process isHanging ifTrue: [ (Delay forSeconds: 30) wait ].
	evaluations add: aSourceString.
	(aSourceString includesSubstring: 'Smalltalk session id asString')
		ifTrue: [ ^ process vmSessionId , '|' , process imageDirectory ].
	((aSourceString includesSubstring: 'andQuit: true')
		and: [ processes imageBehavior ~= #savesSlowly ])
		ifTrue: [ processes crash: process identity ].
	^ processes evaluationResultFor: aSourceString
]

{ #category : 'private' }
GtLFakeControlChannel >> releaseConnection [
	process := nil
]

{ #category : 'initialization' }
GtLFakeControlChannel >> setProcesses: aFakeProcessService [
	processes := aFakeProcessService.
	evaluations := OrderedCollection new
]
