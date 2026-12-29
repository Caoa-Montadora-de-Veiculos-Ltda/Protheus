#INCLUDE 'TOTVS.CH'

/*
* Função.......: M460NUM
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Função criada para Altera o numero da NF nos casos de importação de XML
* Responsável..: R.Melo - TOTVS
* Data.........: 03/10/2024
*/

User Function M460NUM()
    Local aArea := GetArea()

    IF FWIsInCallStack("U_CA07XNF")
        cNumero := cNumNota
    ENDIF

    RestArea(aArea)
Return
