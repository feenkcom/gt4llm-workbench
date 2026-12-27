"
I am the start or the end of one step of an operation, as a Beacon signal.

My data is the step's index and label and the data of its event; my key is the operation's id, so the grouped log shows the step under its operation. The end of a step that did not start is a note ({{gtClass:GtLOperationNoteSignal}}), not me ({{gtMethod:GtLBeaconObserver>>#signalClassFor:in:}}).
"
Class {
	#name : 'GtLStepSignal',
	#superclass : 'GtLSignal',
	#category : 'Gt4Llm-Operations-Beacon-Signals',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Signals'
}
