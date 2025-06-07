#Include "PROTHEUS.CH"
#Include "TOTVS.ch"

/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/
User Function OM010MNU()
    
    aAdd(aRotina,{ "Caoa - Importar Tabela de Preços"  ,"U_ZPECF001()"  ,0 ,3 ,0 ,NIL })
    aAdd(aRotina,{ "Caoa - Atualizar Preços por UF"    ,"U_ZPECF016()"  ,0 ,3 ,0 ,NIL })
    aAdd(aRotina,{ "Caoa - Efetivar Tabela Peças"      ,"U_OMNORMAL()"  ,0 ,3 ,0 ,NIL })
    aAdd(aRotina,{ "Caoa - Efetivar Tabela Garantia"   ,"U_OMGARANTIA()"  ,0 ,3 ,0 ,NIL })

Return

/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/

User Function OMNORMAL()

Local aArea      := GetArea()
Local cParametro := "CMV_PECTPR"
Local lTabNorma  := FWSX6Util():ExistsParam( cParametro)
    
    if !lTabNorma
        U_fcriaPar(cParametro) 
    EndIf
    
    fAtuDA0(cParametro)
   
    RestArea(aArea)
Return

/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/

User Function OMGARANTIA()

Local aArea     := GetArea()
Local cParametro := "CMV_PECTGA"
Local lTabGaran := FWSX6Util():ExistsParam( cParametro )

    if !lTabGaran
        u_fcriaPar(cParametro) 
    EndIf
    
    fAtuDA0(cParametro)

    RestArea(aArea)

Return
/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/
Static Function fAtuDA0(_cPar)
Local cTabela := DA0->DA0_CODTAB
Local cTabPar := GetMv(_cPar , .F. , "")
Local lRet    := .F.

Private qTab  := GetNextAlias()

    If DA0->DA0_ATIVO == '1' .and. DA0->DA0_DATDE <= Date() .and. DA0->DA0_DATATE >= Date() //, DA0_HORATE
        
        if !Empty(cTabPar) 
            if cTabPar <> cTabela
                lRet := fQuery( cTabPar )
            Else
                lRet := .F.
            EndIf
        EndIf

        PUTMV( _cPar , cTabela )
        
        //if lRet    //tratamento futuro
        //    UpdDA0( _cPar,cTabPar )
        //EndIf

    Endif

    If Select(qTab) > 0 
        dbSelectArea(qTab)
        dbCloseArea()
    Endif

Return
/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/
Static Function fQuery( _cTab )
Local cQuery := ""
Local lRet := .F.

    cQuery += " SELECT COUNT(DA0.DA0_CODTAB) AS TOTAL FROM " + RetSqlName("DA0") + " DA0 "
    cQuery += " WHERE   DA0.DA0_FILIAL = '" + xFilial("DA0") + "' "
    cQuery += "     AND DA0.DA0_CODTAB = '" + Alltrim(_cTab) + "' "
    cQuery += "     AND DA0.D_E_L_E_T_ = ' ' "

    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),qTab,.T.,.T.)
    dbSelectArea(qTab)    
    (qTab)->(dbGoTop())
    
    If (qTab)->(!Eof()) .and. (qTab)->TOTAL > 0 
        lRet := .T.
    Else
        lRet := .F.
    ENDIF

Return lRet

static Function UpdDA0(_cPar , _cTab)
Local cUpdate := ""
Local cTabNor := alltrim(GetMv("CMV_PECTPR", .F. , ""))
Local cTabGar := alltrim(GetMv("CMV_PECTGA" , .F. ,""))

    if (_cPar == "CMV_PECTPR" .and. cTabGar == _cTab) .or. (_cPar == "CMV_PECTGA" .and. cTabNor == _cTab)
        Return
    endif

    cUpdate := " Update " + RetSqlName("DA0") + "  "
    cUpdate += "    Set DA0.DA0_ATIVO = '2' "
    cUpdate += " WHERE   DA0.DA0_FILIAL = '" + xFilial("DA0") + "' "
    cUpdate += "     AND DA0.DA0_CODTAB = '" + Alltrim(_cTab) + "' "
    cUpdate += "     AND DA0.D_E_L_E_T_ = ' ' "

    If TcSqlExec(cUpdate) < 0
        Help( ,, "CaoaTec",, TcSqlError() , 1, 0)
    Else
        //MsgInfo("Exclus?o realizada com sucesso!", "CaoaTec")
    EndIf

Return
/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/
USER Function fcriaPar(cVar)
    
Local aParametro := {}
    Default cVar := ""

    If cVar== "CMV_PECTPR"
    
        aadd(aParametro , {"CMV_PECTPR",;
                            "C",;
                            "Tabela de preço Padrão de venda",;
                            "";
                            })
    
    ElseIf cVar =="CMV_PECTGA"
    
        aadd(aParametro , {"CMV_PECTGA",;
                            "C",;
                            "Tabela de preço para Garantia",;
                            "";
                            })
    
    EndIf

    U_zCriaPar(aParametro)

Return


/*/{Protheus.doc} zCriaPar
Função para criação de parâmetros (SX6)
@type function
@author RABELO
@since 03/06/2025
@version 1.0
    @param aPars, Array, Array com os parâmetros do sistema
    @example
    u_zCriaPar(aParametros)
    @see https://terminaldeinformacao.com
    @obs Abaixo a estrutura do array:
        [01] - Parâmetro (ex.: "MV_X_TST")
        [02] - Tipo (ex.: "C")
        [03] - Descrição (ex.: "Parâmetro Teste")
        [04] - Conteúdo (ex.: "123;456;789")
/*/
 
User Function zCriaPar(aPars)
    Local nAtual    := 0
    Local aArea     := GetArea()
    Local aAreaX6   := SX6->(GetArea())
    Default aPars   := {}
     
    DbSelectArea("SX6")
    SX6->(DbGoTop())
     
    //Percorrendo os parâmetros e gerando os registros
    For nAtual := 1 To Len(aPars)
        //Se não conseguir posicionar no parâmetro cria
        If !(SX6->(DbSeek(xFilial("SX6")+aPars[nAtual][1])))
            RecLock("SX6",.T.)
                //Geral
                SX6->X6_VAR      :=    aPars[nAtual][1]
                SX6->X6_TIPO     :=    aPars[nAtual][2]
                SX6->X6_PROPRI   :=    "U"
                //Descrição
                SX6->X6_DESCRIC  :=    aPars[nAtual][3]
                SX6->X6_DSCSPA   :=    aPars[nAtual][3]
                SX6->X6_DSCENG   :=    aPars[nAtual][3]
                //Conteúdo
                SX6->X6_CONTEUD  :=    aPars[nAtual][4]
                SX6->X6_CONTSPA  :=    aPars[nAtual][4]
                SX6->X6_CONTENG  :=    aPars[nAtual][4]
            SX6->(MsUnlock())
        EndIf
    Next
     
    RestArea(aAreaX6)
    RestArea(aArea)
Return
