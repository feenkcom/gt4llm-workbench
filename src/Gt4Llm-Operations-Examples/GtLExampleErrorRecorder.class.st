"
I am the error handler of a process that an example terminates: I record an error that reaches the bottom of that process and end the process.

Without me such an error goes to the image's handler, which quits a headless image, so an example that terminates a process in the middle of its work (an operation's process, a submitter) sets me as its error handler and asserts on {{gtMethod:GtLExampleErrorRecorder>>#errors}}. A process that is terminating already goes on with its unwinding: I never terminate it a second time ({{gtMethod:GtLExampleErrorRecorder>>#handleError:}}).

{{gtClass:GtLOperationCancelExamples}} and the examples of a client use me.
"
Class {
	#name : 'GtLExampleErrorRecorder',
	#superclass : 'Object',
	#instVars : [
		'errors'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleErrorRecorder >> errors [
	^ errors ifNil: [ errors := OrderedCollection new ]
]

{ #category : 'handling' }
GtLExampleErrorRecorder >> handleError: anError [
	"A process that is terminating already goes on with its unwinding: it is never terminated twice (GtLProcessTerminator class>>#terminate:)."

	self errors
		add: anError messageText , ' (' , Processor activeProcess name asString , ')'.
	Processor activeProcess isTerminating ifTrue: [ ^ nil ].
	Processor activeProcess terminate
]
