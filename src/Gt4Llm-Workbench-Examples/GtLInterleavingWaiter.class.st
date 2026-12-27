"
I am a fake waiter that runs an action at my first wait, in the waiting process, as another process would while that wait goes on.

Made with {{gtMethod:GtLInterleavingWaiter class>>#clock:atFirstWait:}}, I let an example show what a user can do in the middle of a long wait (a Stop all, a disable of the workbench) without forking a process; my later waits poll as {{gtClass:GtLFakeWaiter}} does. Used by {{gtClass:GtLWorkbenchStopAllExamples}}, GtLWorkbenchEnablementExamples, GtLWorkbenchScriptingExamples and GtLWorkbenchActivationExamples.
"
Class {
	#name : 'GtLInterleavingWaiter',
	#superclass : 'GtLFakeWaiter',
	#instVars : [
		'firstWaitAction'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLInterleavingWaiter class >> clock: aFakeClock atFirstWait: aBlock [
	^ (self clock: aFakeClock)
		setFirstWaitAction: aBlock;
		yourself
]

{ #category : 'initialization' }
GtLInterleavingWaiter >> setFirstWaitAction: aBlock [
	firstWaitAction := aBlock
]

{ #category : 'waiting' }
GtLInterleavingWaiter >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	firstWaitAction
		ifNotNil: [ :anAction | 
			firstWaitAction := nil.
			anAction value ].
	^ super
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: aCancelBlock
]
