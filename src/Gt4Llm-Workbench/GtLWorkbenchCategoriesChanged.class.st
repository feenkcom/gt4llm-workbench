"
I am announced by a workbench when its categories changed: one added, renamed or removed, a work session moved, a category folded or unfolded.

As a {{gtClass:GtLWorkbenchWorkSessionsChanged}}, I make the Sessions lists, which show the categories, rebuild; the Start card, which shows none, ignores me.
"
Class {
	#name : 'GtLWorkbenchCategoriesChanged',
	#superclass : 'GtLWorkbenchWorkSessionsChanged',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}
