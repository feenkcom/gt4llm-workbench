"
I am the action of a {{gtClass:GtLExampleSnapshotHook}} before the image stops: a client's snapshot of the image, which this example only names.

As a {{gtClass:GtLAction}} I am a step of the stop's plan with my parameter `snapshotName`; {{gtMethod:GtLExampleTakeSnapshotAction>>#performIn:}} takes no snapshot and only says its name. Used through the hook, and by {{gtMethod:GtLLifecycleHookExamples>>#aLifecycleHookAnswersActionsThatThePlanRuns}}.
"
Class {
	#name : 'GtLExampleTakeSnapshotAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleTakeSnapshotAction class >> jsonType [
	^ 'example.takeSnapshot'
]

{ #category : 'declaring' }
GtLExampleTakeSnapshotAction class >> parameters [
	^ {GtLActionParameter named: #snapshotName kind: #string}
]

{ #category : 'instance creation' }
GtLExampleTakeSnapshotAction class >> snapshotName: aName [
	^ self
		with: (Dictionary new
				at: 'snapshotName' put: aName;
				yourself)
]

{ #category : 'accessing' }
GtLExampleTakeSnapshotAction >> intent [
	^ 'a client hook acts before the image stops, such as taking a snapshot of it; this example hook only names its snapshot'
]

{ #category : 'accessing' }
GtLExampleTakeSnapshotAction >> label [
	^ 'Take the snapshot ' , (self at: #snapshotName)
]

{ #category : 'running' }
GtLExampleTakeSnapshotAction >> performIn: aContext [
	aContext
		message: 'snapshot ' , (self at: #snapshotName) , ' named; an example hook takes none'
]
