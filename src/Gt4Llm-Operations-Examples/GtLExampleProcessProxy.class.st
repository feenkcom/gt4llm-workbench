"
I am a stand-in for a process in the examples of the terminate guard, {{gtMethod:GtLOperation class>>#terminateProcess:}}.

I answer as the process does and run a hook once, at the guard's first question.

The guard asks whether a process is terminating before it terminates it. I run my hook the first time I am asked isTerminating, so an example acts right between that check and the terminate: a terminator of higher priority runs there, or the check fails. Make me with {{gtMethod:GtLExampleProcessProxy class>>#process:hook:}}.

{{gtMethod:GtLOperationCancelExamples>>#twoTerminatorsSendOneTerminate}}, {{gtMethod:GtLOperationCancelExamples>>#aTerminateThatFailsBeforeItIsSentLeavesTheProcessToALaterOne}} and the examples of a consumer use me.
"
Class {
	#name : 'GtLExampleProcessProxy',
	#superclass : 'Object',
	#instVars : [
		'process',
		'hook'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleProcessProxy class >> process: aProcess hook: aBlock [
	^ self new setProcess: aProcess hook: aBlock
]

{ #category : 'testing' }
GtLExampleProcessProxy >> isTerminated [
	^ process isTerminated
]

{ #category : 'testing' }
GtLExampleProcessProxy >> isTerminating [
	| anAnswer aHook |
	anAnswer := process isTerminating.
	aHook := hook.
	hook := nil.
	aHook ifNotNil: [ aHook value ].
	^ anAnswer
]

{ #category : 'accessing' }
GtLExampleProcessProxy >> priority [
	^ process priority
]

{ #category : 'initialization' }
GtLExampleProcessProxy >> setProcess: aProcess hook: aBlock [
	process := aProcess.
	hook := aBlock
]

{ #category : 'terminating' }
GtLExampleProcessProxy >> terminate [
	^ process terminate
]
