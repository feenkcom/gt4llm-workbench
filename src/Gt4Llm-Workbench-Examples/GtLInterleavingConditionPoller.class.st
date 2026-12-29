"
I am a fake poller that runs an action at my first wait, in the waiting process, as another process would while that wait goes on.

Made with {{gtMethod:GtLInterleavingConditionPoller class>>#clock:atFirstWait:}}, I let an example show what a user can do in the middle of a long wait (a Stop all, a disable of the workbench) without forking a process; my later waits poll as {{gtClass:GtLFakeConditionPoller}} does. Used by {{gtClass:GtLWorkbenchStopAllExamples}}, {{gtClass:GtLWorkbenchEnablementExamples}}, {{gtClass:GtLWorkbenchScriptingExamples}} and {{gtClass:GtLWorkbenchActivationExamples}}.
"
Class {
	#name : 'GtLInterleavingConditionPoller',
	#superclass : 'GtLFakeConditionPoller',
	#instVars : [
		'firstWaitAction'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLInterleavingConditionPoller class >> clock: aFakeClock atFirstWait: aBlock [
	^ (self clock: aFakeClock)
		setFirstWaitAction: aBlock;
		yourself
]

{ #category : 'initialization' }
GtLInterleavingConditionPoller >> setFirstWaitAction: aBlock [
	firstWaitAction := aBlock
]

{ #category : 'waiting' }
GtLInterleavingConditionPoller >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	firstWaitAction
		ifNotNil: [ :anAction | 
			firstWaitAction := nil.
			anAction value ].
	^ super
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: aCancelBlock
]
