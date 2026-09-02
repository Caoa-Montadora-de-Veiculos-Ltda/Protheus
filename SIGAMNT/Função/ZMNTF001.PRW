#include 'totvs.ch'
#include 'TopConn.ch'

/*
=====================================================================================
Programa.:              MNTF001
Autor....:              CAOA - Valter Carvalho
Data.....:              22/07/2020
Descricao / Objetivo:   Efetua o preenchimento dos campos adicionados, tela de programação O.S, na grid das O.S sem programação (lado esquerdo)  a partie de MNTA9904
Doc. Origem:
Solicitante:            Julia Alcantara
Uso......:              mnta990.prx
=====================================================================================
*/
User function ZMNTF001()
    
    Local cValAux := ""  as character
    Local cTB1    := Nil

    If Type("ParamIXB") == "A" .And. Len(ParamIXB) >= 1 .And. ValType(ParamIXB[1]) == "C" .And. Select(ParamIXB[1]) > 0
        cTB1 := ParamIXB[1]
    EndIf

    // parte da descrição da O.S
    If Type("oDscOrd") == "U"
        FWMsgRun(, {||  InfDscOrd()  }, "", "Obtendo descrição O.S." )
    EndIf

    If cTB1 != Nil .And. Type("oDscOrd") != "U" .And. HMGet(oDscOrd, (cTB1)->ORDEM, @cValAux)
        (cTb1)->COMPDESC := cValAux
    EndIf

    // parte da descrição dos manutenedores
    If Type("oMntOrd") == "U"
        FWMsgRun(, {||  InfMantOrd()  }, "", "Obtendo mantenedor O.S." )
    EndIf

    cValAux := ""
    If cTB1 != Nil .And. Type("oMntOrd") != "U" .And. HMGet(oMntOrd, (cTB1)->ORDEM, @cValAux)
        (cTb1)->COMPMANU := cValAux
    EndIf
Return


/*
=====================================================================================
Programa.:              GetInfOrd
Autor....:              CAOA - Valter Carvalho
Data.....:              14/02/2020
Descricao / Objetivo:   Obter os dados dos mantenedores, para ser usados nos pontos de entrada ZMNTF001 e ZMNTF003
Doc. Origem:
Solicitante:            Julia Alcantara
Uso......:              
===================================================================================== */
Static Function InfMantOrd()

    Local  oTable    := nil             as object
    Local  cAliasTbt := ""              as character
    Local  cAliasQr  := GetNextAlias()  as character
    Local  cCmd      := ""              as character
    Local  cChvAtu   := ""              as character
    Local  cChvAnt   := ""              as character
    Local  cValAcum  := ""              as character

    Public oMntOrd   := HMNew()         as object

    // obter os mantenedores
    If INCLUI = .T.
        // pega as ordens que estão em memoria e prepara uma table temporaria para fazer join com as

        oTable := FWTemporaryTable():New()
            oTable:SetFields({ {"ORDEM", "C", 6, 0} })
            oTable:Create()
            cAliasTbT := oTable:GetAlias()

        PreencheTmpOrd(cAliasTbT)

        cCmd += " SELECT DISTINCT " + CRLF
        cCmd += "      TAB.ORDEM AS ORDEM " + CRLF
        cCmd += "    , CASE " + CRLF
        cCmd += "          WHEN ST0.T0_NOME IS NOT NULL THEN SUBSTR(ST0.T0_NOME,1,25) ELSE SUBSTR(ST1.T1_NOME,1,25) " + CRLF
        cCmd += "    END AS COMPMANU " + CRLF
        cCmd += " FROM " + CRLF
        cCmd += "    " + oTable:GetRealName() + " TAB " + CRLF
        cCmd += "    LEFT JOIN " + RetSqlName("STL") + " STL " + CRLF
        cCmd += "    ON  STL.TL_FILIAL  = '" + FWxFilial("STL") + "' " + CRLF
        cCmd += "    AND STL.TL_ORDEM   = TAB.ORDEM " + CRLF
        cCmd += "    AND STL.D_E_L_E_T_ = ' ' " + CRLF
        cCmd += "    AND STL.TL_TIPOREG IN ( 'M','E')" + CRLF
        cCmd += "        LEFT JOIN " + RetSqlName("ST1") + " ST1 " + CRLF
        cCmd += "        ON  STL.TL_TIPOREG  = 'M' " + CRLF
        cCmd += "        AND ST1.T1_FILIAL  = STL.TL_FILIAL " + CRLF
        cCmd += "        AND ST1.T1_CODFUNC = STL.TL_CODIGO " + CRLF
        cCmd += "        AND ST1.D_E_L_E_T_ = ' ' " + CRLF
        cCmd += "             LEFT JOIN " + RetSqlName("ST0") + " ST0 " + CRLF
        cCmd += "             ON  STL.TL_TIPOREG = 'E' " + CRLF
        cCmd += "             AND STL.TL_FILIAL = ST0.T0_FILIAL " + CRLF
        cCmd += "             AND STL.TL_CODIGO = ST0.T0_ESPECIA " + CRLF
        cCmd += " ORDER BY " + CRLF
        cCmd += "    ORDEM "

        // terminei de pegar as ordens, volto a qry da ordem para o inicio
        (c990STJTMP)->(DbgoTop())
    else
        cCmd += " SELECT DISTINCT " + CRLF
        cCMd += "      STJ.TJ_ORDEM AS ORDEM " + CRLF
        cCmd += "    , CASE  " + CRLF
        cCmd += "          WHEN STJ.TJ_TIPO = '001' THEN STF.TF_NOMEMAN  " + CRLF
        cCmd += "          ELSE utl_raw.cast_to_varchar2(dbms_lob.substr(STJ.TJ_OBSERVA,100,1)) " + CRLF
        cCmd += "      END AS MANUTENC "  + CRLF
        cCmd += "    , STJ.TJ_CODBEM  " + CRLF
        cCmd += " FROM "
        cCmd += "    " + oTable:GetRealName() + " TT2 " + CRLF
        cCmd += "    LEFT JOIN " + RetSqlName("STJ") + " STJ " + CRLF
        cCmd += "    ON  STJ.TJ_FILIAL  = '" + FWxFilial("STJ") + "' " + CRLF
        cCmd += "    AND STJ.TJ_ORDEM   = TT2.ORDEM " + CRLF
        cCmd += "    AND STJ.D_E_L_E_T_ = ' ' " + CRLF        
        cCmd += "       LEFT JOIN " + RetSqlName("STF") + " STF "+ CRLF 
        cCmd += "       ON  STF.TF_FILIAL  = STJ.TJ_FILIAL " + CRLF
        cCmd += "       AND STF.TF_CODBEM  = STJ.TJ_CODBEM " + CRLF
        cCmd += "       AND STF.TF_SERVICO = STJ.TJ_SERVICO " + CRLF
        cCmd += "       AND STF.TF_SEQRELA = STJ.TJ_SEQRELA " + CRLF
        cCmd += "       AND STF.D_E_L_E_T_ =  ' ' " + CRLF
        cCmd += " ORDER BY TT2.TT2_ORDEM "
    EndIf

    cCmd := ChangeQuery(cCmd)
    MPSysOpenQuery(cCmd, cAliasQr)

    While (cAliasQr)->(!Eof())

        cChvAtu := (cAliasQr)->ORDEM
        
        If cChvAtu <> cChvAnt
            cValAcum := " -" + (cAliasQr)->COMPMANU
            cChvAnt  := cChvAtu
        Else
            cValAcum := Alltrim(cValAcum) + " -" + (cAliasQr)->COMPMANU
        EndIf

        HMSet(oMntOrd, cChvAtu, cValAcum)

        (cAliasQr)->(DbSkip())
    EndDo

    (cAliasQr)->(DbCloseArea())

    If oTable <> nil
        oTable:Delete()
    EndIf
Return

/*
=====================================================================================
Programa.:              InfDscOrd
Autor....:              CAOA - Valter Carvalho
Data.....:              14/02/2020
Descricao / Objetivo:   Obter os dados das descrições das O.S., para ser usados nos pontos de entrada ZMNTF001 e ZMNTF003
Doc. Origem:
Solicitante:            Julia Alcantara
Uso......:              
===================================================================================== */
Static Function InfDscOrd()

    Local oTable      := Nil            as object
    Local cAliasQr    := GetNextAlias() as character
    Local cCmd        := ""             as character
    Local cAliasTbT   := ""             as character
    Local cChvAtu     := ""             as character
    Local cChvAnt     := ""             as character
    Local cValAcum    := ""             as character

    Public oDscOrd    := HMNew()        as object

    If INCLUI = .T.
        oTable := FWTemporaryTable():New()
            oTable:SetFields({ {"ORDEM", "C", 6, 0} })
            oTable:Create()
        cAliasTbT := oTable:GetAlias()

        PreencheTmpOrd(cAliasTbT)

        cCmd += " SELECT DISTINCT TJ_ORDEM AS ORDEM " + CRLF
        cCmd += " , CASE WHEN TJ_TIPO = '001' THEN TF_NOMEMAN ELSE utl_raw.cast_to_varchar2(dbms_lob.substr(TJ_OBSERVA,100,1)) END AS MANUTENC "  + CRLF
        cCmd += " , STJ010.TJ_CODBEM  " + CRLF
        cCmd += " FROM " + oTable:GetRealName() + CRLF
        cCmd += " LEFT JOIN " + RetSqlName("STJ") + " ON TJ_FILIAL = '" + FWxFilial("STJ") + "' AND TJ_ORDEM = ORDEM AND STJ010.D_E_L_E_T_ = ' ' " + CRLF
        cCmd += " LEFT JOIN " + RetSqlName("STF") + " ON TF_FILIAL = TJ_FILIAL AND TF_CODBEM = TJ_CODBEM AND TF_SERVICO = TJ_SERVICO AND  TF_SEQRELA = TJ_SEQRELA AND STF010.D_E_L_E_T_ =  ' ' " + CRLF
        cCmd += " ORDER BY ORDEM  " + CRLF

        // terminei de pegar as ordens, volto a qry da ordem para o inicio
        (c990STJTMP)->(DbgoTop())
    else
        cCmd += " SELECT DISTINCT TT2_ORDEM AS ORDEM "
        cCmd += " , CASE WHEN TJ_TIPO = '001' THEN TF_NOMEMAN ELSE utl_raw.cast_to_varchar2(dbms_lob.substr(TJ_OBSERVA,100,1)) END AS MANUTENC "
        cCmd += " , STJ010.TJ_CODBEM  "
        cCmd += " FROM " + RetSqlName("TT2")
        cCmd += " LEFT JOIN " + RetSqlName("STJ") + " ON TJ_FILIAL = TT2_FILIAL AND TJ_ORDEM = TT2_ORDEM AND STJ010.D_E_L_E_T_ = ' ' "
        cCmd += " LEFT JOIN " + RetSqlName("STF") + " ON TF_FILIAL = TJ_FILIAL AND TF_CODBEM = TJ_CODBEM AND TF_SERVICO = TJ_SERVICO AND  TF_SEQRELA = TJ_SEQRELA   AND   STF010.D_E_L_E_T_ =  ' ' "
        cCmd += " WHERE  "
        cCmd += "     TT2_CODIGO = '" + TT1->TT1_CODIGO + "'  "
        cCmd += " AND TT2010.D_E_L_E_T_ = ' '  "
        cCmd += " ORDER BY TT2_ORDEM  "
    EndIf

    cCmd := ChangeQuery(cCmd)
    MPSysOpenQuery(cCmd, cAliasQr)

    While (cAliasQr)->(Eof()) = .F.

        cChvAtu := (cAliasQr)->ORDEM
        If cChvAtu <> cChvAnt
            cValAcum := " -" + (cAliasQr)->MANUTENC
            cChvAnt  := cChvAtu
        Else
            cValAcum := Alltrim(cValAcum) + " -" + (cAliasQr)->MANUTENC
        EndIf
        HMSet(oDscOrd, cChvAtu, cValAcum)

        (cAliasQr)->(DbSkip())
    EndDo

    (cAliasQr)->(DbCloseArea())

    If oTable <> Nil
        oTable:Delete()
    EndIf

Return

/*
=====================================================================================
Programa.:              PreencheTmpOrd
Autor....:              CAOA
Descricao / Objetivo:   Popula a tabela temporaria com as ordens distintas em memoria
                        (c990STJTMP) sem custo O(n2) e com um unico commit.
Uso......:              InfMantOrd / InfDscOrd
=====================================================================================
*/
Static Function PreencheTmpOrd(cAliasTmp)

    Local oCtrl  := HMNew() as object
    Local cOrd   := ""      as character
    Local xDummy := Nil

    (c990STJTMP)->(DBGoTop())
    While (c990STJTMP)->(!Eof())
        cOrd := (c990STJTMP)->TJ_ORDEM
        
        If !HMGet(oCtrl, cOrd, @xDummy)
            HMSet(oCtrl, cOrd, .T.)
            (cAliasTmp)->(DBAppend())
            (cAliasTmp)->ORDEM := cOrd
        EndIf
        
        (c990STJTMP)->(DBSkip())
    End

    (cAliasTmp)->(DBCommit())
    (c990STJTMP)->(DBGoTop())

    HMClean(oCtrl)
Return
