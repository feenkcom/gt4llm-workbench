"
I am an operation whose first wait for its children fails, for the examples that such an operation still writes its end line and settles its end, also when it was terminated ({{gtMethod:GtLOperationCancelExamples>>#aFailingWaitForTheChildrenIsAProblemAndTheOperationStillEnds}}, {{gtMethod:GtLOperationCancelExamples>>#aTerminatedOperationWhoseWaitForItsChildrenFailsStillSettlesItsEnd}}).
"
Class {
	#name : 'GtLExampleFailingWaitOperation',
	#superclass : 'GtLOperation',
	#instVars : [
		'waitFailed'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'running' }
GtLExampleFailingWaitOperation >> waitForChildOperations [
	"My first wait for my children fails."

	waitFailed == true ifTrue: [ ^ super waitForChildOperations ].
	waitFailed := true.
	self error: 'the wait for the children failed'
]
