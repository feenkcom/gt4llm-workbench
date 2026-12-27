"
I am a command for one example of the detached spawn: I wake a waiting process in the middle of the spawn.

The first time my removed variables are read, I signal the semaphore given with {{gtMethod:GtLExampleSignallingCommand>>#readSignal:}}. Of a detached spawn only the making of its shell line reads them, so a process that waits on the semaphore runs at that moment and opens files: {{gtMethod:GtLHostExamples>>#aFileOpenedDuringASpawnDoesNotLeakIntoTheDetachedProcess}} shows that none of them reaches the detached process.
"
Class {
	#name : 'GtLExampleSignallingCommand',
	#superclass : 'GtLCommand',
	#instVars : [
		'readSignal'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'initialization' }
GtLExampleSignallingCommand >> readSignal: aSemaphore [
	readSignal := aSemaphore
]

{ #category : 'accessing' }
GtLExampleSignallingCommand >> removedVariables [
	readSignal
		ifNotNil: [ :aSemaphore | 
			readSignal := nil.
			aSemaphore signal ].
	^ super removedVariables
]
