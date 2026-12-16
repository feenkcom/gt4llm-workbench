"
I am the default code transfer: I send nothing at the first start. Gather, Sync and Update still exchange through Epicea files, as my superclass does; the work session may also commit and push from its own repositories.
"
Class {
	#name : 'GtLNothingAtStartCodeTransfer',
	#superclass : 'GtLCodeTransfer',
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'persistence' }
GtLNothingAtStartCodeTransfer class >> jsonType [
	^ 'independent'
]
