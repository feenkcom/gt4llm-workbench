"
I am the error of an entry point that finds no active workbench; my messageText is the reason and says what to do.

The scripts' entry points {{gtMethod:GtLWorkbenchActivation class>>#workbench}} and {{gtMethod:GtLWorkbenchActivation class>>#activate:}} signal me when the workbench is disabled in this image, enabled only from its next start (a build script that saves the image enables it so, {{gtMethod:GtLWorkbenchActivation class>>#enableAtNextStart}}, and it activates when the saved image starts), being disabled, in an agent image, or when another live workbench image holds the root's lease. Every entry point signals me ({{gtMethod:GtLWorkbenchActivation>>#startUp}}) when gt4llm has no session reading layer, the workbench's baseline is not loaded or the host cannot replace files atomically.
"
Class {
	#name : 'GtLWorkbenchNotActivated',
	#superclass : 'Error',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}
