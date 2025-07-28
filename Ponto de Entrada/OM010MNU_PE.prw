<<<<<<< Updated upstream
#Include "PROTHEUS.CH"
#Include "TOTVS.ch"
#INCLUDE "FWMVCDEF.CH"
#include "Topconn.ch"

/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/
#Define eol chr(13)+chr(10)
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
Local _oSay		 := Nil
Private cTabPr   := "TN"    
    
    if !lTabNorma
        U_fcriaPar(cParametro) 
    EndIf
    if !("GARANTIA" $ UPPER(DA0->DA0_DESCRI))
        //fAtuDA0(cParametro)
        FwMsgRun(,{ |_oSay| fAtuDA0( cParametro, @_oSay ) }, "Preparando Atualizazao da Tabela de Preco ", "Aguarde...")
    Else
          MsgInfo("Tabela de Garantia não pode ser utlizada para os Orcamentos Normal," + eol + " Operção será cancelada","Atencao")
    endif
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

Local aArea      := GetArea()
Local cParametro := "CMV_PECTGA"
Local lTabGaran  := FWSX6Util():ExistsParam( cParametro )
Local _oSay		 := Nil

Private cTabPr := "TG" 
    
    if !lTabGaran
        u_fcriaPar(cParametro) 
    EndIf
    
    if ("GARANTIA" $ UPPER(DA0->DA0_DESCRI))
        //fAtuDA0(cParametro)
        FwMsgRun(,{ |_oSay| fAtuDA0( cParametro, @_oSay ) }, "Preparando Atualizaca da Tabela de Preco de Garantia ", "Aguarde...")
    Else
        MsgInfo("Tabela de Venda não pode ser utlizada para os Orcamentos Garantia," + eol + " Operção será cancelada","Atencao")
    Endif
    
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
Static Function fAtuDA0(_cPar,_oSay)
Local cTabela := DA0->DA0_CODTAB
Local cTabPar := GetMv(_cPar , .F. , "")
Local lRet    := .F.

Private nTotal := 0
Private qTab   := GetNextAlias()

    If DA0->DA0_ATIVO == '1' .and. DA0->DA0_DATDE <= Date() .and. DA0->DA0_DATATE >= Date() //, DA0_HORATE
        
        if !Empty(cTabPar) 
            if cTabPar <> cTabela
                lRet := fQuery( cTabPar )
            Else
                lRet := .F.
            EndIf
        EndIf
        
        PUTMV( _cPar , cTabela )
        
        if UpdVS1( cTabPar,cTabela )
            UpdVS3(@_oSay)
            UpdVS1( cTabela," " )
        EndIf
        
        //if lRet    //tratamento futuro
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

static Function UpdVS1(cTabPar,cTabela)
Local cUpdate := ""
Local lRet    := .F.
    
    cUpdate := " Update " + RetSqlName("VS1") + "  VS1 "
    if !Empty(cTabela)
        cUpdate += "    Set VS1.VS1_OK      = '" + cTabPr + "' "
        cUpdate += "      , VS1.VS1_XTABPR  = '" + Alltrim(cTabela) + "' "
    Else
        cUpdate += "    Set VS1.VS1_OK      = '  ' "
    endIf
    cUpdate += " WHERE  VS1.VS1_FILIAL  = '" + xFilial("VS1")+ "' "
    cUpdate += "     AND VS1.VS1_XPICKI = ' ' "
    if Empty(cTabela)
        cUpdate += "     AND VS1.VS1_OK      = '" + cTabPr + "' "
    EndIf
    cUpdate += "     AND VS1.VS1_XTABPR = '" + cTabPar + "'"
    cUpdate += "     AND VS1.D_E_L_E_T_ = ' ' "

    If TcSqlExec(cUpdate) < 0
        Help( ,, "CaoaTec",, TcSqlError() , 1, 0)
        lRet    := .F.
    Else
        //MsgInfo("Exclus?o realizada com sucesso!", "CaoaTec")
        lRet    := .T.
    EndIf

Return lRet



static Function UpdVS3(_oSay)
Local cQuery  := ""
Local lRet    := .F.
Local qTabVs1 := GetNextAlias()    
Local nOrcAtu := 0
    
    cQuery := " SELECT VS1_NUMORC, R_E_C_N_O_ as NUMREC"
    cQuery += " FROM " + RetSqlName("VS1") + " VS1 "
    cQuery += " WHERE "
    cQuery += "         VS1.VS1_FILIAL = '" + xFilial("VS1")+ "' "
    cQuery += "     AND VS1.VS1_OK     = '" + cTabPr + "'"
    cQuery += "     AND VS1.VS1_XPICKI = ' ' "
    cQuery += "     AND VS1.D_E_L_E_T_ = ' ' "
    
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),qTabVs1,.T.,.T.)
    dbSelectArea(qTabVs1)    
    
    Count To nTotal
    
    (qTabVs1)->(dbGoTop())
       
    DbSelectArea("VS1")
    While (qTabVs1)->(!Eof())
        nOrcAtu++
        VS1->(DbGoTo((qTabVs1)->NUMREC))
        _cNumOrc := VS1->VS1_NUMORC 
        
        Begin Transaction  
            U_XFUNIPOSTO( _cNumOrc )
        End Transaction
        
        _oSay:SetText( StrZero(nTotal,7) + " Orcamentos - Encontrados ..." + StrZero(nOrcAtu,7)+ " Orcamentos Atualzados "  )    
            
        (qTabVs1)->(DbSkip())

    EndDo

        
    MsgInfo("Foram Atualizados "  + StrZero(nOrcAtu,7)+ " orcamentos com a Tabela " + DA0->DA0_CODTAB ,	"Atencao")
Return lRet
/*


/*
===========================================================================================
Programa.:              
Autor....:              CAOA - 
Data.....:              27/06/2025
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


 
=======
#Include "PROTHEUS.CH"
#Include "TOTVS.ch"
#INCLUDE "FWMVCDEF.CH"
#include "Topconn.ch"

/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              07/03/2022
Descricao / Objetivo:      
===========================================================================================
*/
#Define eol chr(13)+chr(10)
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
Local _oSay		 := Nil
Private cTabPr   := "TN"    
    
    if !lTabNorma
        U_fcriaPar(cParametro) 
    EndIf
    if !("GARANTIA" $ UPPER(DA0->DA0_DESCRI))
        //fAtuDA0(cParametro)
        FwMsgRun(,{ |_oSay| fAtuDA0( cParametro, @_oSay ) }, "Preparando Atualizazao da Tabela de Preco ", "Aguarde...")
    Else
          MsgInfo("Tabela de Garantia não pode ser utlizada para os Orcamentos Normal," + eol + " Operção será cancelada","Atencao")
    endif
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

Local aArea      := GetArea()
Local cParametro := "CMV_PECTGA"
Local lTabGaran  := FWSX6Util():ExistsParam( cParametro )
Local _oSay		 := Nil

Private cTabPr := "TG" 
    
    if !lTabGaran
        u_fcriaPar(cParametro) 
    EndIf
    
    if ("GARANTIA" $ UPPER(DA0->DA0_DESCRI))
        //fAtuDA0(cParametro)
        FwMsgRun(,{ |_oSay| fAtuDA0( cParametro, @_oSay ) }, "Preparando Atualizaca da Tabela de Preco de Garantia ", "Aguarde...")
    Else
        MsgInfo("Tabela de Venda não pode ser utlizada para os Orcamentos Garantia," + eol + " Operção será cancelada","Atencao")
    Endif
    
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
Static Function fAtuDA0(_cPar,_oSay)
Local cTabela := DA0->DA0_CODTAB
Local cTabPar := GetMv(_cPar , .F. , "")
Local lRet    := .F.

Private nTotal := 0
Private qTab   := GetNextAlias()

    If DA0->DA0_ATIVO == '1' .and. DA0->DA0_DATDE <= Date() .and. DA0->DA0_DATATE >= Date() //, DA0_HORATE
        
        if !Empty(cTabPar) 
            if cTabPar <> cTabela
                lRet := fQuery( cTabPar )
            Else
                lRet := .F.
            EndIf
        EndIf
        
        PUTMV( _cPar , cTabela )
        
        if UpdVS1( cTabPar,cTabela )
            UpdVS3(@_oSay)
            UpdVS1( cTabela," " )
        EndIf
        
        //if lRet    //tratamento futuro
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

static Function UpdVS1(cTabPar,cTabela)
Local cUpdate := ""
Local lRet    := .F.
    
    cUpdate := " Update " + RetSqlName("VS1") + "  VS1 "
    if !Empty(cTabela)
        cUpdate += "    Set VS1.VS1_OK      = '" + cTabPr + "' "
        cUpdate += "      , VS1.VS1_XTABPR  = '" + Alltrim(cTabela) + "' "
    Else
        cUpdate += "    Set VS1.VS1_OK      = '  ' "
    endIf
    cUpdate += " WHERE  VS1.VS1_FILIAL  = '" + xFilial("VS1")+ "' "
    cUpdate += "     AND VS1.VS1_XPICKI = ' ' "
    if Empty(cTabela)
        cUpdate += "     AND VS1.VS1_OK      = '" + cTabPr + "' "
    EndIf
    cUpdate += "     AND VS1.VS1_XTABPR = '" + cTabPar + "'"
    cUpdate += "     AND VS1.D_E_L_E_T_ = ' ' "

    If TcSqlExec(cUpdate) < 0
        Help( ,, "CaoaTec",, TcSqlError() , 1, 0)
        lRet    := .F.
    Else
        //MsgInfo("Exclus?o realizada com sucesso!", "CaoaTec")
        lRet    := .T.
    EndIf

Return lRet



static Function UpdVS3(_oSay)
Local cQuery  := ""
Local lRet    := .F.
Local qTabVs1 := GetNextAlias()    
Local nOrcAtu := 0
    
    cQuery := " SELECT VS1_NUMORC, R_E_C_N_O_ as NUMREC"
    cQuery += " FROM " + RetSqlName("VS1") + " VS1 "
    cQuery += " WHERE "
    cQuery += "         VS1.VS1_FILIAL = '" + xFilial("VS1")+ "' "
    cQuery += "     AND VS1.VS1_OK     = '" + cTabPr + "'"
    cQuery += "     AND VS1.VS1_XPICKI = ' ' "
    cQuery += "     AND VS1.D_E_L_E_T_ = ' ' "
    
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),qTabVs1,.T.,.T.)
    dbSelectArea(qTabVs1)    
    
    Count To nTotal
    
    (qTabVs1)->(dbGoTop())
       
    DbSelectArea("VS1")
    While (qTabVs1)->(!Eof())
        nOrcAtu++
        VS1->(DbGoTo((qTabVs1)->NUMREC))
        _cNumOrc := VS1->VS1_NUMORC 
        
        Begin Transaction  
            U_XFUNIPOSTO( _cNumOrc )
        End Transaction
        
        _oSay:SetText( StrZero(nTotal,7) + " Orcamentos - Encontrados ..." + StrZero(nOrcAtu,7)+ " Orcamentos Atualzados "  )    
            
        (qTabVs1)->(DbSkip())

    EndDo

        
    MsgInfo("Foram Atualizados "  + StrZero(nOrcAtu,7)+ " orcamentos com a Tabela " + DA0->DA0_CODTAB ,	"Atencao")
Return lRet
/*


/*
===========================================================================================
Programa.:              
Autor....:              CAOA - 
Data.....:              27/06/2025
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


>>>>>>> Stashed changes
