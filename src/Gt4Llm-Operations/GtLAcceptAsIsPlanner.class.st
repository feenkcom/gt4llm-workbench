"
I plan Accept as is: the repair that leaves what an operation left as it is.

It is for an operation that did not end done and whose undo cannot or should not run (impossible, failed, or it may have run): the user decides that the state is fine. My plan has one step, a {{gtClass:GtLAcceptAsIsAction}}, which changes nothing; once it ended done the operation is repaired, its undo is no longer pending and every other repair of it is refused. My gate is the runner's repair rule ({{gtMethod:GtLOperationRunner>>#repairRefusalOf:on:}}) and, since I stop nothing, a refusal while the operation still owns a process that runs ({{gtMethod:GtLOperationRunner>>#ownedProcessRefusalOf:on:}}). Ask for me with {{gtMethod:GtLOperation>>#acceptAsIsPlanOn:}}.
"
Class {
	#name : 'GtLAcceptAsIsPlanner',
	#superclass : 'GtLUndoPlanner',
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'planning' }
GtLAcceptAsIsPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| anOperation |
	anOperation := self operationFor: aRequest from: aFacts.
	aPlan repairs: anOperation id.
	aPlan label: (self labelOf: anOperation).
	aPlan journalsInParent: anOperation plan journalsInParent.
	aPlan
		add: (GtLAcceptAsIsAction
				with: (Dictionary new
						at: 'operation' put: aPlan repairs;
						at: 'label' put: anOperation label;
						yourself))
]

{ #category : 'accessing' }
GtLAcceptAsIsPlanner >> kindKey [
	^ 'acceptAsIs'
]

{ #category : 'accessing' }
GtLAcceptAsIsPlanner >> labelFor: aRequest [
	^ 'Accept as is ' , (aRequest at: self requestKey)
]

{ #category : 'accessing' }
GtLAcceptAsIsPlanner >> labelOf: anOperation [
	^ 'Accept as is ' , anOperation label
]

{ #category : 'planning' }
GtLAcceptAsIsPlanner >> refusalOf: aRequest from: aFacts [
	| anOperation aRunner |
	anOperation := self operationFor: aRequest from: aFacts.
	anOperation
		ifNil: [ ^ 'no operation ' , (aRequest at: self requestKey) , ' ran on '
				, aFacts target id ].
	aRunner := aFacts target environment runner.
	^ (aRunner repairRefusalOf: anOperation id on: aFacts target)
		ifNil: [ aRunner ownedProcessRefusalOf: anOperation id on: aFacts target ]
]

{ #category : 'accessing' }
GtLAcceptAsIsPlanner >> requestKey [
	^ 'acceptOf'
]
