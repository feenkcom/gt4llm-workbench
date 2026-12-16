"
I build the steps of Apply gathered changes: a guard that the gathered changes have a selection, then the selected changes applied one by one to the manager image, with the step's progress and the per-change report as the operation's result. A change of a class the manager lacks is skipped with its reason.
"
Class {
	#name : 'GtLChangesApplyStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#instVars : [
		'changes'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLChangesApplyStepBuilder class >> workSession: aWorkSession changes: aGatheredChanges [
	^ (self workSession: aWorkSession) setChanges: aGatheredChanges
]

{ #category : 'building' }
GtLChangesApplyStepBuilder >> addStepsTo: anOperation [
	(anOperation
		addStep: 'Check the selected changes'
		do: [ :aStep | 
			changes ifNil: [ self error: 'no gathered changes: gather the changes first' ].
			changes selectedEntries
				ifEmpty: [ self error: 'no change is selected: select the changes to apply' ].
			aStep
				message: changes selectedEntries size printString , ' of '
						, changes entries size printString , ' changes selected' ])
		beGuard: 'refuses without gathered changes or without a selected change; nothing is applied yet'.
	(anOperation
		addStep: 'Apply the selected changes to the manager image'
		do: [ :aStep | 
			| aReport |
			aReport := changes applySelectedIn: aStep.
			anOperation result: aReport.
			aStep message: aReport summary ])
		beCommitPoint: 'applies each selected change to the manager image through Epicea; a change of a class the manager lacks is skipped with its reason, and the report says what was applied'
]

{ #category : 'accessing' }
GtLChangesApplyStepBuilder >> label [
	^ 'Changes apply'
]

{ #category : 'initialization' }
GtLChangesApplyStepBuilder >> setChanges: aGatheredChanges [
	changes := aGatheredChanges
]
