"
I am one disabling of the workbench run in the background, as the Coder toggle of {{gtClass:GtLWorkbenchActivation}} runs it.

Disabling applies the quit policy, which may stop every work session and wait for them, so the UI does not wait for it: {{gtMethod:GtLWorkbenchDisabling>>#runInBackgroundThen:}}. My Disabling view says whether I run, disabled the workbench, were refused because operations still run, or failed, and lists the work sessions left running; when I was refused, my action ""Cancel them and disable"" runs a disabling that cancels the operations first.
"
Class {
	#name : 'GtLWorkbenchDisabling',
	#superclass : 'Object',
	#instVars : [
		'enablement',
		'stopsOperations',
		'state',
		'left',
		'problem'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchDisabling class >> of: anEnablement stoppingOperations: aBoolean [
	^ self new setEnablement: anEnablement stoppingOperations: aBoolean
]

{ #category : 'accessing' }
GtLWorkbenchDisabling >> enablement [
	^ enablement
]

{ #category : 'views' }
GtLWorkbenchDisabling >> gtDisablingFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Disabling';
		priority: 1;
		question: 'Did disabling the workbench end, and which work sessions did it leave running?';
		items: [ {'State' -> self stateText}
				, (left collect: [ :each | 'Left running' -> each ]) ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value'
			text: [ :each | 
				each value isString
					ifTrue: [ each value ]
					ifFalse: [ each value title asString , ' · ' , each value status printString ] ];
		send: [ :each | each value ];
		actionUpdateButton
]

{ #category : 'actions' }
GtLWorkbenchDisabling >> gtStopOperationsActionFor: anAction [
	<gtAction>
	state = #refused ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons cancel;
		label: 'Cancel them and disable';
		tooltip: 'Cancels the running operations, then disables the workbench, in the background';
		priority: 1;
		action: [ :aButton | 
			(self class of: enablement stoppingOperations: true)
				runInBackgroundThen: [ :aDisabling | 
					BlTaskAction
						enqueueElement: aButton
						action: [ aButton phlow spawnObject: aDisabling ] ] ]
]

{ #category : 'accessing' }
GtLWorkbenchDisabling >> left [
	^ left
]

{ #category : 'printing' }
GtLWorkbenchDisabling >> printOn: aStream [
	aStream
		nextPutAll: 'Disabling: ';
		nextPutAll: self stateText
]

{ #category : 'accessing' }
GtLWorkbenchDisabling >> problem [
	^ problem
]

{ #category : 'running' }
GtLWorkbenchDisabling >> run [
	state := #running.
	[ stopsOperations
		ifTrue: [ enablement disableStoppingOperations ]
		ifFalse: [ enablement disable ].
	left := self workSessionsNotStopped.
	state := #disabled ]
		on: GtLWorkbenchDisableRefused
		do: [ :aRefusal | 
			problem := aRefusal messageText.
			state := #refused ]
]

{ #category : 'running' }
GtLWorkbenchDisabling >> runInBackgroundThen: anEndBlock [
	"As background work of the image's workbench (GtLWorkbenchEnablement>>#inBackgroundOfTheExistingWorkbench:named:then:); anEndBlock gets me once I ended. An error of mine is my problem, one of anEndBlock is my problem too."

	state := #running.
	enablement
		inBackgroundOfTheExistingWorkbench: [ [ self run ]
				on: Error
				do: [ :anError | 
					problem := anError messageText asString.
					state := #failed ] ]
		named: 'GtL disable the workbench'
		then: [ :aValue | 
			[ anEndBlock cull: self ]
				on: Error
				do: [ :anError | problem := 'after disabling: ' , anError messageText asString ] ]
]

{ #category : 'initialization' }
GtLWorkbenchDisabling >> setEnablement: anEnablement stoppingOperations: aBoolean [
	enablement := anEnablement.
	stopsOperations := aBoolean.
	state := #pending.
	left := #()
]

{ #category : 'accessing' }
GtLWorkbenchDisabling >> state [
	^ state
]

{ #category : 'views' }
GtLWorkbenchDisabling >> stateText [
	state = #pending ifTrue: [ ^ 'not run yet' ].
	state = #running ifTrue: [ ^ 'disabling the workbench…' ].
	state = #disabled ifTrue: [ ^ 'the workbench is disabled' ].
	state = #refused ifTrue: [ ^ 'refused: ' , problem ].
	^ 'failed: ' , problem
]

{ #category : 'accessing' }
GtLWorkbenchDisabling >> workSessionsNotStopped [
	"By default the quit policy keeps the work sessions running; otherwise these are the ones its Stop all left. A work session whose state is not known yet is among them."

	^ enablement existingActivation
		ifNil: [ #() ]
		ifNotNil: [ :anActivation | 
			anActivation workbench workSessions
				reject: [ :each | each status state = GtLWorkSessionState stopped ] ]
]
