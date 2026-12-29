"
I am an operation whose outcome cannot be computed, for the example that its end is settled all the same ({{gtMethod:GtLInstallReleaseExamples>>#anEndWhoseOutcomeFailsIsSettledAllTheSame}}).
"
Class {
	#name : 'GtLExampleFailingOutcomeOperation',
	#superclass : 'GtLOperation',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleFailingOutcomeOperation >> outcome [
	^ self error: 'an outcome that cannot be computed'
]
