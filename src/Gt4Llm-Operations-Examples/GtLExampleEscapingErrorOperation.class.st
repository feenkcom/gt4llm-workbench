"
I am an operation whose run fails outside the handlers of its steps, with an error whose text cannot be read ({{gtClass:GtLExampleUnreadableError}}), for the examples that a scheduler ends such an operation once ({{gtMethod:GtLOperationCancelExamples>>#anErrorThatEscapesItsRunEndsTheOperationOnceWithItsCause}}, {{gtMethod:GtLOperationCancelExamples>>#anErrorThatEscapesItsRunUnderTheInlineSchedulerEndsTheOperationFailedWithItsCause}}, {{gtMethod:GtLWorkbenchOperationExamples>>#anErrorThatEscapesAnOperationIsAMonitorError}}).
"
Class {
	#name : 'GtLExampleEscapingErrorOperation',
	#superclass : 'GtLOperation',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'running' }
GtLExampleEscapingErrorOperation >> runSteps [
	GtLExampleUnreadableError new signal
]
