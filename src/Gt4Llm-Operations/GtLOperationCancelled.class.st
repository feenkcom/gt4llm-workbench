"
I am signalled inside an operation's process when the operation is cancelled.

{{gtMethod:GtLOperation>>#cancel}} only notes and journals the cancel, stops the processes the operation owns and cancels its child operations; the operation's process signals me at its next wait ({{gtMethod:GtLOperationStep>>#checkCancel}}) or before its next step. The step that runs ends as cancelled, the pending undo runs, and the operation ends cancelled.
"
Class {
	#name : 'GtLOperationCancelled',
	#superclass : 'Error',
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}
