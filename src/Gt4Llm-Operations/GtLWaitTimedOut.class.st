"
I am signalled by a wait whose time ran out before what it waits for came.

{{gtMethod:GtLOperation>>#waitWithin:}} signals me when the operation did not end in time. A handler of {{gtClass:GtLWaitFailed}} handles me too; lastSeen tells where what it waited for was.
"
Class {
	#name : 'GtLWaitTimedOut',
	#superclass : 'GtLWaitFailed',
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}
