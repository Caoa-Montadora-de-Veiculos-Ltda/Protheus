#include 'totvs.ch'

/*
=====================================================================================
Programa.:              ZMNTF003
Autor....:              CAOA - Valter Carvalho
Data.....:              22/07/2020
Descricao / Objetivo:   Preencher o campo Descrição e mantenedores ao mover a manutenção das O.S. programadas. 
Doc. Origem:
Solicitante:            Julia Alcantara
Uso......:              mnta990.prx
===================================================================================== */

User Function ZMNTF003(cTbOsProg)

    Local aRet As Array
    Local cValAux As Character
    Local cTB2 aS Character
    
    cValAux := ""
    cTB2  := cTbOsProg  //Carrega variáveis de Entrada e Saí­da
    aRet  := {}

    // tratamento para se nao houver nenhuma ordem a programar
    If Type("oDscOrd") == "U" .OR. Type("oMntOrd") == "U"
        u_ZMNTF001()
    EndIf

    // parte da descrição da O.S
    If Type("oDscOrd") != "U" .And. HMGet(oDscOrd, (cTB2)->ORDEM, @cValAux)
        aadd(aRet, {"COMPDESC", cValAux})
    EndIf

    // mantenedores
    cValAux := ""
    If Type("oMntOrd") != "U" .And. HMGet(oMntOrd, (cTB2)->ORDEM, @cValAux)
        aadd(aRet, {"COMPMANU", cValAux})
    EndIf

Return(aRet)
