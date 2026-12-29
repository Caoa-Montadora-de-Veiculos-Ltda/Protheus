#include "Totvs.ch"
#include "rwmake.ch"


User Function FA100ROT()

Local aRotina := aClone(PARAMIXB[1])//Adiciona Rotina Customizada a EnchoiceBar

aAdd( aRotina, { "*Audit Trail" ,"U_ZGENAUDIT('SE5', SE5->(RECNO()))", 0 , 7 })

Return aRotina
