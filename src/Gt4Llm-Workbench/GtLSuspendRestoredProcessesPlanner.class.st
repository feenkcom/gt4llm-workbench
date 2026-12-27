"
I plan Suspend the restored processes: the agent image suspends the processes its snapshot brought back, which were running evaluated code when it was saved.

My kind is {{gtMethod:GtLOperationKind class>>#suspendRestoredProcesses}}, for a running image with such a process. One evaluation in the image asks its startup run to suspend them ({{gtClass:GtLImageEvaluateAction}}), then the image status is read again. Nothing is lost: they stay in the image, held for Resume or Terminate ({{gtClass:GtLHeldProcessesPlanner}}).
"
Class {
	#name : 'GtLSuspendRestoredProcessesPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLSuspendRestoredProcessesPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The image's startup run does it, through image.evaluate; it rewrites the image status, which is read again."
	aPlan
		add: (GtLImageEvaluateAction
				label: 'Suspend the processes the snapshot brought back'
				source: 'GtLStartupRun current suspendRestoredProcesses').
	aPlan add: GtLReadImageStatusAction new.
	^ aPlan
]

{ #category : 'accessing' }
GtLSuspendRestoredProcessesPlanner >> kindKey [
	^ #suspendRestoredProcesses
]
