"
I am an event of an operation that neither starts nor ends it or one of its steps, as a Beacon signal.

Such events are the check of a step, a recorded undo, progress, a commit, a cancel request and an undo that runs. I am a one-shot signal: in the grouped log I am a note of the open event of my operation ({{gtMethod:GtLLogEvent>>#notes}}).
"
Class {
	#name : 'GtLOperationNoteSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Operations-Beacon-Signals',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Signals'
}
